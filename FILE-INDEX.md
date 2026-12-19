# File Index — ESAL-DAY01-AWS-v1.0.0

All files: status **GENERATED** (2026-12-19). None has been executed against AWS.

| Package path | Repository destination | Action | Purpose | Backlog | Dependencies |
|---|---|---|---|---|---|
| `SOURCE/CLAUDE.md` | `CLAUDE.md` | RENAME + REPLACE (backup) | Complete project instructions v2.1.0 for Claude Code | ENV-006 | — |
| `SOURCE/README.md` | `README.md` | REPLACE (backup) | Project README | — | — |
| `SOURCE/automation/aws-cli/check-workstation.sh` | same | REPLACE (was empty) | macOS/Linux/Git Bash workstation check | ENV-008 | bash 3.2+, AWS CLI |
| `SOURCE/automation/aws-cli/Test-Workstation.ps1` | same | ADD | Windows workstation check | ENV-008 | PowerShell 5.1/7, AWS CLI |
| `SOURCE/automation/aws-cli/day01-aws-status.sh` | same | ADD | Read-only Day 01 acceptance checks + evidence + inventory | AWS-001..006, NET-001..007, SSM, TF | bash, AWS CLI v2, temporary credentials |
| `SOURCE/infrastructure/terraform/ssm-test.tf` | same | ADD | Temporary SSM test instance (toggle) | SSM-003..005 | network module, iam.tf, variables public_subnet_cidr/dc_private_ip/name_prefix |
| `SOURCE/infrastructure/terraform/tests/ssm_test.tftest.hcl` | same | ADD | Offline tests for ssm-test.tf | TF-007 | Terraform ≥ 1.11 (`terraform test`, mock providers) |
| `SOURCE/infrastructure/inventory/README.md` | same | ADD | How the inventory is produced | NET-007 | day01-aws-status.sh |
| `SOURCE/evidence/README.md` | same | ADD | Evidence naming and sanitisation rules | — | — |
| `SOURCE/evidence/{aws,test-results,screenshots}/.gitkeep` | same | ADD | Keep evidence folders in Git | — | — |
| `SOURCE/tests/aws/day01-test-plan.md` | same | ADD | 27 acceptance test cases | All Day 01 | — |
| `README.md` | package only | — | Package overview | — | — |
| `CHANGELOG.md` | package only | — | Package changes | — | — |
| `IMPLEMENTATION-GUIDE.md` | package only | — | Steps 0–8 to finish Day 01 | All | — |
| `EXECUTION-LOG.md` | package only (can be copied to docs later) | — | Actual work performed + pending procedures | All | — |
| `ARCHITECTURE.md` | package only | — | Day 01 footprint and decisions | — | — |
| `FILE-INDEX.md` | package only | — | This index | — | — |
| `AWS/budget/budget.json.example` | package only | — | Budget definition template for the CLI | AWS-005 | AWS CLI |
| `AWS/budget/notifications.json.example` | package only | — | Budget alert template for the CLI | AWS-005 | AWS CLI |
| `DOCUMENTATION/repository-cleanup.md` | package only | — | Clean-up recommendations and open decision | — | — |
| `TESTS/README.md` | package only | — | Pointer to the test plan | — | — |
| `EVIDENCE/README.md` | package only | — | Why there is no evidence in the package | — | — |
| `REPOSITORY-INTEGRATION/file-mapping.md` | package only | — | Destinations and conflicts | — | — |
| `REPOSITORY-INTEGRATION/copy-procedures.md` | package only | — | Safe copy (bash + PowerShell) | — | git |
| `REPOSITORY-INTEGRATION/integration-checklist.md` | package only | — | Owner tick-list | — | — |
