# Day 01 — Test Plan and Test Cases

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Document** | Day 01 Test Plan — AWS Foundation & Cloud Architecture |
| **Version** | 1.0.0 |
| **Status** | GENERATED — tests NOT EXECUTED |
| **Last updated** | 2026-12-19 |
| **Scope** | Acceptance tests for the Day 01 backlog (ENV, AWS, NET, SSM, TF) |

> Every *Actual result* cell is `[pending]` until the test is executed. Fill it only with
> observed output and link the evidence file. Never mark a test PASSED without running it.

## 1. Strategy

| Layer | Tool | What it proves |
|---|---|---|
| Workstation | `check-workstation.sh` / `Test-Workstation.ps1` | Tools and versions on each computer |
| Terraform logic | `terraform fmt`, `terraform validate`, `terraform test` (mocked provider) | Code is valid; toggles and validations behave |
| Terraform intent | `terraform plan` (reviewed) | AWS accepts the configuration; exact resources to create |
| Live AWS state | `day01-aws-status.sh` (read-only) | What really exists in the account |
| Runtime | Session Manager on the SSM test instance | SSM model works without inbound ports |

## 2. Entry and exit criteria

- **Entry:** `.gitignore` committed; AWS CLI authenticated with temporary credentials (`AWS_PROFILE=esal`).
- **Exit:** all test cases PASSED or explicitly BLOCKED with a reason; SSM test instance destroyed;
  `day01-aws-status.sh` final run with `FAIL=0` and `CST-01` PASS.

## 3. Test cases

| ID | Backlog | Test | Command / procedure | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|---|---|
| TC-ENV-01 | ENV-001/003/004/006 | macOS workstation | `./automation/aws-cli/check-workstation.sh --profile esal --region us-east-1` | All `[PASS]`, `RESULT: READY` | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-ENV-008-macos-workstation.txt` |
| TC-ENV-02 | ENV-002/003/004/006 | Windows workstation | `.\automation\aws-cli\Test-Workstation.ps1 -ProfileName esal -Region us-east-1` | All `[PASS]`, `RESULT: READY` | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-ENV-008-windows-workstation.txt` |
| TC-ENV-03 | ENV-008 | Same account on both computers | `aws sts get-caller-identity` on each | Same Account; ARN is not `:root` | [pending] | NOT EXECUTED | (in TC-ENV-01/02 output) |
| TC-ENV-04 | ENV-005 | Git ignores secrets | `git check-ignore -v infrastructure/terraform/terraform.tfstate backend.hcl` | Both matched by `.gitignore` rules | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-ENV-005-gitignore.txt` |
| TC-AWS-01 | AWS-002 | Root MFA | `day01-aws-status.sh` → ACC-02 | `[PASS] ACC-02` | [pending] | NOT EXECUTED | `evidence/aws/<date>-day01-aws-status.txt` |
| TC-AWS-02 | AWS-003 | Root has no access keys | → ACC-03 | `[PASS] ACC-03` | [pending] | NOT EXECUTED | same |
| TC-AWS-03 | AWS-004 | Daily identity is not root | → ACC-01 | `[PASS] ACC-01` | [pending] | NOT EXECUTED | same |
| TC-AWS-04 | AWS-005 | Budget alerts exist | → ACC-05 | `[PASS] ACC-05` + budget listed | [pending] | NOT EXECUTED | same |
| TC-AWS-05 | AWS-006 | Region | → ACC-04 | `[PASS] ACC-04 … us-east-1` | [pending] | NOT EXECUTED | same |
| TC-TF-01 | TF-007 | Formatting | `terraform fmt -recursive -check` | No output, exit 0 | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-TF-007-validate.txt` |
| TC-TF-02 | TF-007 | Validation | `terraform validate` | `Success! The configuration is valid.` | [pending] | NOT EXECUTED | same |
| TC-TF-03 | TF-007 | Offline tests | `terraform test` | All runs pass (`offline.tftest.hcl` + `ssm_test.tftest.hcl`) | [pending] | NOT EXECUTED | same |
| TC-TF-04 | bootstrap | State bucket controls | → TFS-01..05 | 5 × `[PASS]` | [pending] | NOT EXECUTED | `evidence/aws/<date>-day01-aws-status.txt` |
| TC-TF-05 | TF-001..006 | Main plan reviewed | `terraform plan -out=day01.tfplan` | First apply: `33 to add, 0 to change, 0 to destroy` (see IMPLEMENTATION-GUIDE §5) | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-TF-plan.txt` |
| TC-NET-01 | NET-001 | VPC | → NET-01 | `[PASS]` 10.20.0.0/16, DNS on | [pending] | NOT EXECUTED | status file |
| TC-NET-02 | NET-002 | Public subnet | → NET-02 | `[PASS]` 10.20.1.0/24, auto-assign IPv4 | [pending] | NOT EXECUTED | status file |
| TC-NET-03 | NET-003 | Private subnet decision | → NET-03 | `[INFO]` not created (by design) | [pending] | NOT EXECUTED | status file |
| TC-NET-04 | NET-004/005 | IGW + default route | → NET-04, NET-05 | 2 × `[PASS]` | [pending] | NOT EXECUTED | status file |
| TC-NET-05 | NET-006 | No public admin ports | → NET-06, NET-07 | 2 × `[PASS]` | [pending] | NOT EXECUTED | status file |
| TC-NET-06 | NET-007 | Inventory | `infrastructure/inventory/network-inventory.md` generated | Real IDs, account masked | [pending] | NOT EXECUTED | inventory file |
| TC-IAM-01 | SSM-001/002 | Role, policies, profile | → IAM-01..03 | 3 × `[PASS]` | [pending] | NOT EXECUTED | status file |
| TC-SSM-01 | SSM-003/004 | Test instance plan | `enable_ssm_test_instance = true` → `terraform plan` | `3 to add` (SG, egress rule, instance) | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-SSM-plan.txt` |
| TC-SSM-02 | SSM-004 | Agent registers | `aws ssm describe-instance-information` (3–5 min after start) | `nexora-ssm-test` instance `Online`, Ubuntu 24.04 | [pending] | NOT EXECUTED | `evidence/aws/<date>-day01-SSM-004-agent.txt` |
| TC-SSM-03 | SSM-005 | Session without inbound ports | `aws ssm start-session --target <id>`; inside: `whoami`, `hostname -I` | `ssm-user`, `10.20.1.250`; SG has 0 ingress rules | [pending] | NOT EXECUTED | `evidence/aws/<date>-day01-SSM-005-session.txt` |
| TC-SSM-04 | cleanup | Test instance destroyed | `enable_ssm_test_instance = false` → plan → apply | Plan `3 to destroy` (only ssm-test resources); afterwards CST-01 PASS | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-SSM-cleanup.txt` |
| TC-X-01 | acceptance | Second computer shares state | On the other computer: `terraform init -backend-config=backend.hcl` → `terraform plan` | `No changes. Your infrastructure matches the configuration.` | [pending] | NOT EXECUTED | `evidence/test-results/<date>-day01-TF-crosscheck.txt` |
| TC-X-02 | acceptance | Final status | `day01-aws-status.sh` | `FAIL=0`, `CST-01` PASS (no instances) | [pending] | NOT EXECUTED | final status file |

## 4. Acceptance criteria mapping

| Day 01 criterion | Test cases |
|---|---|
| AWS CLI works on both computers | TC-ENV-01, TC-ENV-02, TC-ENV-03 |
| Terraform works on both computers | TC-ENV-01/02, TC-X-01 |
| MFA active | TC-AWS-01 |
| VPC configured | TC-NET-01..04 |
| Security Groups configured | TC-NET-05 |
| IAM Role created | TC-IAM-01 |
| SSM operational on a test instance | TC-SSM-01..03 |
| Terraform structure validated | TC-TF-01..03, TC-TF-05 |
| Cost control prepared | TC-AWS-04, TC-SSM-04, TC-X-02 |

## 5. Known limitations

- `terraform test` uses a mocked AWS provider: it validates logic, not AWS acceptance.
- `Test-Workstation.ps1` has not been executed by the author of the scripts (no PowerShell in
  the build environment); TC-ENV-02 is its first real run.
- `day01-aws-status.sh` was tested against a simulated AWS CLI only; TC-AWS-* are its first real run.
