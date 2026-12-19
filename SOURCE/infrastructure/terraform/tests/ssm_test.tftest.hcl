# -----------------------------------------------------------------------------
# Offline tests for ssm-test.tf (Day 01 SSM-004/005). Run: terraform test
# The AWS provider is mocked: these tests check Terraform logic only (toggles,
# validation, security settings). They do NOT prove that AWS accepts the
# configuration or that the SSM Agent registers - that is TC-SSM-02/03.
# -----------------------------------------------------------------------------

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
  mock_data "aws_ami" {
    defaults = {
      id = "ami-0aaaabbbbccccdddd"
    }
  }
}

run "ssm_test_disabled_by_default" {
  command = plan

  assert {
    condition     = length(aws_instance.ssm_test) == 0 && length(aws_security_group.ssm_test) == 0
    error_message = "The SSM test instance and its security group must not exist by default."
  }
}

run "ssm_test_enabled" {
  command = plan

  variables {
    enable_ssm_test_instance = true
  }

  assert {
    condition     = aws_instance.ssm_test[0].private_ip == "10.20.1.250"
    error_message = "Test instance must use 10.20.1.250 (temporary range)."
  }
  assert {
    condition     = aws_instance.ssm_test[0].metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required."
  }
  assert {
    condition     = aws_instance.ssm_test[0].root_block_device[0].encrypted && aws_instance.ssm_test[0].root_block_device[0].volume_type == "gp3"
    error_message = "Root volume must be encrypted gp3."
  }
  assert {
    condition     = aws_vpc_security_group_egress_rule.ssm_test_https[0].from_port == 443 && aws_vpc_security_group_egress_rule.ssm_test_https[0].to_port == 443
    error_message = "The only egress rule must be TCP 443."
  }
  assert {
    condition     = aws_instance.ssm_test[0].tags["Name"] == "nexora-ssm-test"
    error_message = "Name tag must be nexora-ssm-test."
  }
}

run "ssm_test_ip_equal_to_dc_is_rejected" {
  command = plan

  variables {
    enable_ssm_test_instance = true
    ssm_test_private_ip      = "10.20.1.10"
  }

  expect_failures = [var.ssm_test_private_ip]
}

run "ssm_test_ip_outside_subnet_is_rejected" {
  command = plan

  variables {
    ssm_test_private_ip = "10.20.2.250"
  }

  expect_failures = [var.ssm_test_private_ip]
}
