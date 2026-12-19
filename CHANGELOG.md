# Changelog — ESAL-DAY01-AWS

## [1.0.0] — 2026-12-19

### Added
- `automation/aws-cli/day01-aws-status.sh` — read-only Day 01 acceptance checks (23 IDs), evidence file and live network inventory with masked account ID.
- `automation/aws-cli/Test-Workstation.ps1` — Windows workstation readiness check (AWS CLI ≥ 2.32.0, Terraform ≥ 1.11, Session Manager plugin, Git, Python, AMI parameters).
- `infrastructure/terraform/ssm-test.tf` — temporary SSM test instance (`enable_ssm_test_instance`, default `false`) with a dedicated egress-443-only security group.
- `infrastructure/terraform/tests/ssm_test.tftest.hcl` — offline tests for the SSM test toggle, IMDSv2, encryption and IP validation.
- `infrastructure/inventory/README.md`, `evidence/README.md` (+ folder structure), `tests/aws/day01-test-plan.md` (27 test cases).
- Package documents: IMPLEMENTATION-GUIDE, EXECUTION-LOG, ARCHITECTURE, FILE-INDEX, repository clean-up, budget JSON templates, repository integration guides.

### Changed (repository files, with backup)
- `automation/aws-cli/check-workstation.sh` — was 0 bytes; now the full macOS/Linux readiness check.
- `README.md` — documentation-package README replaced by the project README.
- `claude.md` → `CLAUDE.md` — truncated 264-line file replaced by the complete project instructions v2.1.0 (from the claude.ai project; first sections have minor wording updates relative to the old file).

### Not changed
- All existing Terraform files, Day 02 automation, documentation and `.gitignore`.

### Supersedes
- The SSM test section of `compute.tf` in `ESAL-DAY01-SOURCE-v1.0.0` (removed in the repository) is replaced by `ssm-test.tf`; variable and output names are unchanged, so the PDF execution guide commands still work.
