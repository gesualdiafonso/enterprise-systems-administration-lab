# Implementation Guide — Finishing Day 01

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Package** | ESAL-DAY01-AWS-v1.0.0 |
| **Status** | GENERATED — procedures NOT EXECUTED |
| **Last updated** | 2026-12-19 |
| **Scope** | Everything still open in Day 01 after the repository review of 2026-12-19 |
| **Companion** | `ESAL-DAY01-Execution-Guide-v1.0.0.pdf` (detailed console and installation steps) |

This guide is the **short path to close Day 01**. It starts by measuring what already exists in
AWS (read-only), so you only execute the steps that are really missing.

Conventions: commands run from the **repository root** unless stated. On Windows, run `.sh`
scripts in **Git Bash** (installed with Git for Windows); `.ps1` scripts in PowerShell 7.
Replace `<...>` placeholders, including the angle brackets.

---

## Step 0 — Integrate this package

Follow `REPOSITORY-INTEGRATION/copy-procedures.md`, then tick
`REPOSITORY-INTEGRATION/integration-checklist.md`. Commit the integration on a branch before
running anything against AWS.

## Step 1 — Workstations (ENV-001..ENV-008) · both computers

```bash
# macOS (Terminal) — and Windows Git Bash for the same script
aws login --profile esal                 # or: aws sso login --profile esal
export AWS_PROFILE=esal
./automation/aws-cli/check-workstation.sh --profile esal --region us-east-1 \
  | tee "evidence/test-results/$(date +%Y%m%d)-day01-ENV-008-macos-workstation.txt"
```

```powershell
# Windows PowerShell 7
aws login --profile esal
$env:AWS_PROFILE = "esal"
.\automation\aws-cli\Test-Workstation.ps1 -ProfileName esal -Region us-east-1 |
    Tee-Object -FilePath "evidence/test-results/$(Get-Date -Format yyyyMMdd)-day01-ENV-008-windows-workstation.txt"
```

Expected: every line `[PASS]` and `RESULT: READY` on **both** computers (TC-ENV-01/02/03).
If a tool is missing, install it with the PDF guide (ENV-001..ENV-006) and re-run.

## Step 2 — Measure the real AWS state (read-only)

```bash
./automation/aws-cli/day01-aws-status.sh
```

The script writes `evidence/aws/<date>-day01-aws-status.txt` and
`infrastructure/inventory/network-inventory.md`. Use its result to decide what to do next:

| Result | Meaning | Go to |
|---|---|---|
| ACC-02 / ACC-03 FAIL | Root MFA missing / root access keys present | Step 3 |
| ACC-01 FAIL | You are using the root user | Step 3 (create `esal-admin` / Identity Center) |
| ACC-05 FAIL | No budget | Step 3 |
| TFS-01 FAIL | State bucket not created | Step 4 |
| NET-01 FAIL (and TFS-01 PASS) | Main Terraform not applied | Step 5 |
| NET-06 / NET-07 FAIL | A security group exposes admin ports | **Stop** — send the evidence file for review |
| CST-01 WARN | An instance exists (billable) | Check what it is before continuing |
| All PASS except SSM-01 info | Foundation done | Step 6 |

## Step 3 — Account security (AWS-001..AWS-006)

Console procedures are in the PDF guide (Phase 1, Phase 3, Phase 4). Summary:

1. **AWS-002** Root → Security credentials → assign MFA (two devices recommended).
2. **AWS-003** Root → Access keys must be empty.
3. **AWS-004** Daily identity: IAM user `esal-admin` + MFA + `aws login` (keeps Free-plan credits),
   or IAM Identity Center (creates an AWS Organization — on the Free plan this upgrades the
   account and expires credits; decide consciously).
4. **AWS-005** Budget: console (*Billing → Budgets → Create budget → Customize → Cost budget*,
   alerts Actual 50/80/100 % + Forecasted 100 %), or CLI with the templates in `AWS/budget/`:

```bash
cp AWS/budget/budget.json.example /tmp/budget.json                 # set the amount
cp AWS/budget/notifications.json.example /tmp/notifications.json   # set your email
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
aws budgets create-budget --account-id "$ACCOUNT_ID" \
  --budget file:///tmp/budget.json --notifications-with-subscribers file:///tmp/notifications.json
```

> AWS Budgets sends **alerts**; it does not stop resources or cap spending.

Re-run `day01-aws-status.sh`: ACC-01..ACC-05 must be PASS.

## Step 4 — Terraform remote state (bootstrap) — only if TFS-01 FAILED

```bash
cd infrastructure/terraform/bootstrap
terraform init
terraform validate
terraform plan -out=bootstrap.tfplan        # expected: Plan: 7 to add, 0 to change, 0 to destroy
```

Review the plan (bucket `nexora-tfstate-<account-id>-us-east-1`, versioning, encryption,
public access block, ownership controls, TLS-only policy, lifecycle). Then:

```bash
terraform apply bootstrap.tfplan
terraform output -raw state_bucket_name
cd ..
cp backend.hcl.example backend.hcl          # set bucket = "<value printed above>"
```

Keep `bootstrap/terraform.tfstate` in a private place outside the repository (it is git-ignored).
`backend.hcl` is git-ignored too.

## Step 5 — Main configuration: validate, plan, apply (TF-001..TF-007, NET, SSM-001..003)

```bash
cd infrastructure/terraform
terraform init -backend-config=backend.hcl -reconfigure   # -reconfigure: safe if it was init'ed without backend before
terraform fmt -recursive -check
terraform validate
terraform test                                            # offline.tftest.hcl + ssm_test.tftest.hcl
terraform plan -out=day01.tfplan
terraform show -no-color day01.tfplan > "../../evidence/test-results/$(date +%Y%m%d)-day01-TF-plan.txt"
```

**Expected first plan (nothing applied yet): `Plan: 33 to add, 0 to change, 0 to destroy.`**

| Origin | Resources | Count |
|---|---|---|
| `module.network` | VPC, Internet Gateway, public subnet, route table, default route, route-table association, default security group (locked down) | 7 |
| `security.tf` | `nexora-dc-sg` + 14 AD/DNS ingress rules **from 10.20.0.0/16 only** + 7 egress rules | 22 |
| `iam.tf` | `nexora-ec2-ssm-role`, 2 policy attachments, `nexora-ec2-ssm-profile` | 4 |

Before applying, confirm in the plan:

- **No** `aws_instance` (NX-DC01 stays off: `create_dc = false`).
- **No** ingress rule with `0.0.0.0/0`; no port 22 or 3389.
- **No** NAT Gateway, no VPC endpoint, no Elastic IP.
- Nothing to **change** or **destroy**. If the plan differs (for example because resources
  from an earlier apply exist), **do not apply**: send the plan text for review.

```bash
terraform apply day01.tfplan
cd ../.. && ./automation/aws-cli/day01-aws-status.sh
```

Expected: NET-01..NET-07 and IAM-01..IAM-03 PASS; inventory generated (NET-007).

## Step 6 — Systems Manager test (SSM-004, SSM-005) and cleanup

Cost: a `t3.micro` Linux instance, an 8 GiB gp3 volume and one public IPv4 address are billed
**while they exist**. Run the test and destroy it in the same session.

```bash
cd infrastructure/terraform
echo 'enable_ssm_test_instance = true' >> terraform.tfvars
terraform plan -out=ssm-test.tfplan         # expected: Plan: 3 to add (SG, egress rule, instance)
terraform apply ssm-test.tfplan
terraform output -raw ssm_test_instance_id  # = <INSTANCE_ID>
```

Wait 3–5 minutes, then:

```bash
aws ssm describe-instance-information \
  --query "InstanceInformationList[].[InstanceId,PingStatus,PlatformName,PlatformVersion,AgentVersion]" \
  --output table | tee "../../evidence/aws/$(date +%Y%m%d)-day01-SSM-004-agent.txt"
aws ssm start-session --target <INSTANCE_ID>
```

Inside the session:

```bash
whoami                                  # ssm-user
hostname -I                             # 10.20.1.250
sudo snap services amazon-ssm-agent     # enabled / active
exit
```

Copy the session output to `evidence/aws/<date>-day01-SSM-005-session.txt`. Then clean up:

```bash
# set enable_ssm_test_instance = false in terraform.tfvars (edit the line)
terraform plan -out=ssm-cleanup.tfplan  # expected: Plan: 0 to add, 0 to change, 3 to destroy
terraform apply ssm-cleanup.tfplan      # only after confirming the 3 resources are the ssm-test ones
```

> If the cleanup plan lists **any** other resource to destroy, do not apply.

## Step 7 — Second computer (shared state)

```bash
git pull
cd infrastructure/terraform
cp backend.hcl.example backend.hcl      # same bucket value as on the first computer
terraform init -backend-config=backend.hcl
terraform plan                          # expected: No changes. Your infrastructure matches the configuration.
```

Save the output as `evidence/test-results/<date>-day01-TF-crosscheck-<windows|macos>.txt`.

## Step 8 — Close Day 01

```bash
./automation/aws-cli/day01-aws-status.sh   # expected: FAIL=0, CST-01 PASS (no instances)
git status                                 # no .tfstate, .tfplan, terraform.tfvars, backend.hcl, .terraform/
```

1. Fill the *Actual result* column of `tests/aws/day01-test-plan.md`.
2. Apply the repository clean-up decisions (`DOCUMENTATION/repository-cleanup.md`).
3. Commit (suggested): `feat(day01): SSM test, AWS status checks, evidence and inventory`.
4. Send the evidence files (account ID already masked) so the EXECUTION-LOG can be completed
   and Day 01 statuses moved to EXECUTED / TESTED / VALIDATED.

## What keeps existing after Day 01

| Resource | Hourly cost |
|---|---|
| S3 state bucket | No hourly cost (storage and requests only) |
| VPC, subnet, IGW, route table, security groups | No |
| IAM role and instance profile | No |
| AWS Budget | See the AWS Budgets pricing page |
| EC2 instances | **None** after Step 6 cleanup |

Pricing references: <https://aws.amazon.com/ec2/pricing/on-demand/> ·
<https://aws.amazon.com/vpc/pricing/> · <https://aws.amazon.com/ebs/pricing/> ·
<https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/>
