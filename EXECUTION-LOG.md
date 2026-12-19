# Day 01 — Execution Log

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Package** | ESAL-DAY01-AWS-v1.0.0 |
| **Last updated** | 2026-12-19 |
| **Rule** | Only actually performed work is recorded. Nothing below claims an AWS action happened. |

Status vocabulary: PLANNED · GENERATED · IMPLEMENTED · EXECUTED · TESTED · VALIDATED · BLOCKED · FAILED.

## A. Work performed by Claude on 2026-12-19 (outside AWS)

### A.1 Repository inspection

| Item | Observation (from the uploaded ZIP `enterprise-systems-administration-lab.zip`) |
|---|---|
| Git | Branch `day01/aws-foundation` at `c4e6792` (pushed to `origin`, **not merged** into `main` at `90e02e3`); working tree clean; no state, plan, tfvars, `backend.hcl`, `.terraform/` or `.DS_Store` tracked. Last commit (2026-12-19) added `check-workstation.sh` with 0 bytes |
| Terraform | `bootstrap/` and main configuration present; `.terraform/` folders and lock files (AWS provider 6.73.0, 4 platform hashes) show `terraform init` was run on 2026-11-23 |
| Backend | Main `.terraform/` contains no backend configuration file — no evidence that the S3 backend was initialised |
| Bootstrap state | No `bootstrap/terraform.tfstate` in the ZIP (correct if kept outside the repository; otherwise bootstrap not applied) |
| SSM test | The Day 01 test instance had been removed from `compute.tf` (replaced by NX-DC01, Day 02) |
| `automation/aws-cli/check-workstation.sh` | **0 bytes** |
| `Test-Workstation.ps1` | Missing |
| `claude.md` | 264 lines, truncated mid-sentence ("Do not") |
| `README.md` | Contains the documentation-package README, not a project README |
| `evidence/`, `infrastructure/inventory/`, `tests/` | Missing |
| Day 01 evidence / execution log | None |

### A.2 Files generated

See `FILE-INDEX.md` (status of every file: **GENERATED**).

### A.3 Offline validations actually executed

| Check | Command / method | Result |
|---|---|---|
| HCL syntax of `ssm-test.tf`, `ssm_test.tftest.hcl` together with the repository configuration (11 `.tf` + 2 test files) | `python-hcl2` parser | PASS |
| Duplicate variables / outputs / resources; undeclared variables; module outputs; dangling references | Scripted cross-check against the repository code | PASS — none found |
| Expected plan size | Resource count from code | 33 (default), 36 (with SSM test) — to be confirmed by `terraform plan` |
| `day01-aws-status.sh` | `bash -n`, ShellCheck (`-S warning`) | PASS |
| `day01-aws-status.sh` behaviour | Run against a **simulated** AWS CLI, scenario "compliant account" | 21 PASS, 0 FAIL, exit 0; account ID masked in evidence and inventory |
| `day01-aws-status.sh` failure detection | Simulated scenario with no MFA, root keys, no budget, no bucket, SSH open to 0.0.0.0/0, RDP from a public /32, running instance | 6 FAIL + 1 WARN detected, exit 1 |
| `check-workstation.sh` | `bash -n`, ShellCheck, run with simulated tool versions (2.33.1 accepted, 2.31.9 rejected) | PASS |
| `Test-Workstation.ps1` | — | NOT TESTED (no PowerShell available) |
| `terraform fmt` / `validate` / `test` / `plan` | — | NOT EXECUTED — Terraform registry and releases are not reachable from the build environment |
| Copy procedure (bash) | Executed on a throwaway copy of the uploaded repository (branch `day01/aws-foundation` @ `c4e6792`) | PASS — 13 copied, 0 skipped, backups git-ignored, exec bits `100755` |

## B. Procedures to be executed by the project owner

Fill each block with observed results only. Copy the block for each computer where relevant.

| Procedure | Guide step | Test cases | Status | Evidence | Issues / resolution |
|---|---|---|---|---|---|
| Integrate package into repository | Step 0 | — | PENDING | — | |
| Workstation check — macOS | Step 1 | TC-ENV-01, TC-ENV-03 | PENDING | | |
| Workstation check — Windows | Step 1 | TC-ENV-02, TC-ENV-03 | PENDING | | |
| Baseline AWS status | Step 2 | — | PENDING | | |
| Root MFA / root keys / daily identity | Step 3 | TC-AWS-01..03 | PENDING | | |
| Budget alerts | Step 3 | TC-AWS-04 | PENDING | | |
| Region and AZ confirmation | Step 3 | TC-AWS-05 | PENDING | | |
| Bootstrap state bucket | Step 4 | TC-TF-04 | PENDING | | |
| fmt / validate / test | Step 5 | TC-TF-01..03 | PENDING | | |
| Plan reviewed (33 to add expected) | Step 5 | TC-TF-05 | PENDING | | |
| Apply network, SG, IAM | Step 5 | TC-NET-01..06, TC-IAM-01 | PENDING | | |
| SSM test instance up | Step 6 | TC-SSM-01, TC-SSM-02 | PENDING | | |
| Session Manager shell | Step 6 | TC-SSM-03 | PENDING | | |
| SSM test cleanup | Step 6 | TC-SSM-04 | PENDING | | |
| Second-computer cross-check | Step 7 | TC-X-01 | PENDING | | |
| Final status run | Step 8 | TC-X-02 | PENDING | | |

### Procedure record template

```text
## Procedure: <name>
Date / computer : <YYYY-MM-DD> / <macOS | Windows>
Commands used   : <exact commands>
Expected result : <from the guide>
Actual result   : <observed output summary>
Status          : <EXECUTED | TESTED | VALIDATED | FAILED | BLOCKED>
Evidence        : <evidence/... file>
Issues          : <problem and resolution, if any>
```
