# -----------------------------------------------------------------------------
# ssm-test.tf - Day 01 SSM-004 / SSM-005: temporary Systems Manager test instance
# Design: docs/cloud/systems-manager.md, docs/networking/security-groups.md
#
# PURPOSE
#   Prove the SSM administration model end to end BEFORE NX-DC01 exists:
#     instance profile (nexora-ec2-ssm-profile) + outbound HTTPS + ZERO inbound
#     rules  ->  the instance registers in Systems Manager and Session Manager
#     opens a shell without SSH, without a key pair and without open ports.
#
# LIFECYCLE (all resources here exist only while the toggle is true)
#   enable_ssm_test_instance = true   -> terraform plan/apply   -> run the test
#   enable_ssm_test_instance = false  -> terraform plan/apply   -> destroyed
#   Billed while it exists (EC2 compute while running, EBS, public IPv4).
#   Destroy it the same day the test is done.
#
# WHAT IS CREATED WHEN ENABLED (3 resources)
#   aws_security_group.ssm_test                 nexora-ssm-test-sg, no ingress
#   aws_vpc_security_group_egress_rule.ssm_test_https  TCP 443 to 0.0.0.0/0
#   aws_instance.ssm_test                       nexora-ssm-test (Ubuntu 24.04)
#
# WHY A DEDICATED SECURITY GROUP
#   The test must not reuse nexora-dc-sg (that group carries the AD rules of the
#   future domain controller). Egress is limited to HTTPS: the SSM Agent only
#   needs the ssm / ssmmessages / ec2messages endpoints over TCP 443. DNS goes
#   to the Amazon resolver (VPC base + 2), which security groups do not filter.
#
# FILE-LOCAL VARIABLES AND OUTPUTS
#   Kept in this file on purpose, so adding or removing the test touches no
#   other file (variables.tf / outputs.tf stay unchanged).
#
# VALIDATE (after apply, see tests/aws/day01-test-plan.md TC-SSM-*)
#   aws ssm describe-instance-information \
#     --query "InstanceInformationList[].[InstanceId,PingStatus,PlatformName]"
#   aws ssm start-session --target <instance-id>
# -----------------------------------------------------------------------------

variable "enable_ssm_test_instance" {
  description = "Create the temporary Day 01 SSM test instance. Set back to false right after the test."
  type        = bool
  default     = false
}

variable "ssm_test_instance_type" {
  description = "Instance type of the SSM test instance (smallest suitable burstable type)."
  type        = string
  default     = "t3.micro"
}

variable "ssm_test_private_ip" {
  description = "Fixed private IP of the test instance, in the 'temporary instances' range 10.20.1.200-254 (docs/networking/ip-addressing.md)."
  type        = string
  default     = "10.20.1.250"

  validation {
    condition = (
      can(cidrhost("${var.ssm_test_private_ip}/32", 0)) &&
      cidrhost("${var.ssm_test_private_ip}/${split("/", var.public_subnet_cidr)[1]}", 0) == cidrhost(var.public_subnet_cidr, 0) &&
      !contains([for i in [0, 1, 2, 3, -1] : cidrhost(var.public_subnet_cidr, i)], var.ssm_test_private_ip) &&
      var.ssm_test_private_ip != var.dc_private_ip
    )
    error_message = "ssm_test_private_ip must be a usable address inside public_subnet_cidr, not AWS-reserved and different from dc_private_ip."
  }
}

# Latest official Ubuntu Server 24.04 LTS (Noble) amd64 image with a gp3 root
# volume, published by Canonical (owner 099720109477). Official Ubuntu AMIs ship
# with the SSM Agent preinstalled (snap); the test confirms it.
data "aws_ami" "ubuntu_2404" {
  count = var.enable_ssm_test_instance ? 1 : 0

  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Dedicated security group: NO ingress rules at all.
resource "aws_security_group" "ssm_test" {
  count = var.enable_ssm_test_instance ? 1 : 0

  name        = "${var.name_prefix}-ssm-test-sg"
  description = "Day 01 SSM test - no inbound rules; outbound HTTPS only"
  vpc_id      = module.network.vpc_id

  tags = {
    Name    = "${var.name_prefix}-ssm-test-sg"
    Purpose = "temporary-ssm-validation"
  }
}

# Outbound HTTPS only: SSM, SSM messages and EC2 messages endpoints.
resource "aws_vpc_security_group_egress_rule" "ssm_test_https" {
  count = var.enable_ssm_test_instance ? 1 : 0

  security_group_id = aws_security_group.ssm_test[0].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS to the Systems Manager regional endpoints"
}

resource "aws_instance" "ssm_test" {
  count = var.enable_ssm_test_instance ? 1 : 0

  ami           = data.aws_ami.ubuntu_2404[0].id
  instance_type = var.ssm_test_instance_type

  subnet_id                   = module.network.public_subnet_id
  private_ip                  = var.ssm_test_private_ip
  associate_public_ip_address = true # outbound HTTPS to SSM without a NAT Gateway
  vpc_security_group_ids      = [aws_security_group.ssm_test[0].id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name

  # No key_name: access exclusively through Session Manager.

  monitoring = false # basic (free) CloudWatch metrics only

  # Avoid surplus CPU-credit charges on a short-lived burstable instance.
  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name    = "${var.name_prefix}-ssm-test"
    Purpose = "temporary-ssm-validation"
  }
}

output "ssm_test_instance_id" {
  description = "ID of the temporary SSM test instance (null when disabled)."
  value       = try(aws_instance.ssm_test[0].id, null)
}

output "ssm_test_session_command" {
  description = "Session Manager command for the test instance (uses AWS_PROFILE)."
  value       = try("aws ssm start-session --target ${aws_instance.ssm_test[0].id}", null)
}
