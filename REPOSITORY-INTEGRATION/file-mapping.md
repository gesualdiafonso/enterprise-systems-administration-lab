# File Mapping — ESAL-DAY01-AWS-v1.0.0 → repository

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Repository state inspected** | Uploaded ZIP `enterprise-systems-administration-lab.zip` (2026-12-19): branch `day01/aws-foundation` @ `c4e6792`, clean working tree |
| **Rule** | Nothing with content is overwritten without a backup and an explicit entry below |

`SOURCE/` mirrors the repository root: `SOURCE/<path>` → `<path>`.

## 1. Mapping

| Package path | Repository destination | Repository state | Action | Backlog |
|---|---|---|---|---|
| `SOURCE/CLAUDE.md` | `CLAUDE.md` | `claude.md` exists, **264 lines, truncated**, older wording | **RENAME + REPLACE** (`git mv claude.md CLAUDE.md`, backup first) | ENV-006 |
| `SOURCE/README.md` | `README.md` | Has content: the documentation-package README | **REPLACE with backup** (`README.md.day01.bak`, git-ignored) | — |
| `SOURCE/automation/aws-cli/check-workstation.sh` | same | **0 bytes** | REPLACE (empty) | ENV-008 |
| `SOURCE/automation/aws-cli/Test-Workstation.ps1` | same | absent | ADD | ENV-008 |
| `SOURCE/automation/aws-cli/day01-aws-status.sh` | same | absent | ADD | AWS-001..006, NET-001..007, SSM, TF |
| `SOURCE/infrastructure/terraform/ssm-test.tf` | same | absent | ADD | SSM-004, SSM-005 |
| `SOURCE/infrastructure/terraform/tests/ssm_test.tftest.hcl` | same | absent | ADD | TF-007 |
| `SOURCE/infrastructure/inventory/README.md` | same | folder absent | ADD | NET-007 |
| `SOURCE/evidence/README.md` | same | folder absent | ADD | — |
| `SOURCE/evidence/{aws,test-results,screenshots}/.gitkeep` | same | absent | ADD | — |
| `SOURCE/tests/aws/day01-test-plan.md` | same | folder absent | ADD | acceptance |

Package-only (do **not** copy): `README.md`, `CHANGELOG.md`, `IMPLEMENTATION-GUIDE.md`,
`EXECUTION-LOG.md`, `FILE-INDEX.md`, `ARCHITECTURE.md`, `AWS/`, `DOCUMENTATION/`, `TESTS/`,
`EVIDENCE/`, `REPOSITORY-INTEGRATION/` at the package root.

## 2. Repository files intentionally NOT changed

`infrastructure/terraform/{versions,providers,backend,variables,network,security,iam,compute,dhcp,outputs}.tf`,
`modules/network/*`, `bootstrap/*`, `terraform.tfvars.example`, `tests/offline.tftest.hcl`,
all `docs/`, `automation/powershell/*`, `day02-preflight.sh`, `run-dc-script.sh`,
`set-lab-secrets.sh`, `.gitignore`, `LICENSE`.

`ssm-test.tf` declares its own variables and outputs, so `variables.tf`, `outputs.tf` and
`terraform.tfvars.example` did not need to change.

## 3. Conflicts and resolutions

| Conflict | Resolution |
|---|---|
| `claude.md` (lowercase, truncated) vs `CLAUDE.md` | Rename in Git (keeps history) and replace with the complete v2.1.0 text from the claude.ai project. Claude Code looks for `CLAUDE.md`; the lowercase name is not found on Linux |
| `README.md` describes the documentation package | Replaced by a project README; old text kept in `README.md.day01.bak` |
| `check-workstation.sh` empty | Replaced (nothing to lose) |
| Expected plan in the PDF guide (14) vs current code (33) | The repository code grew (AD-ready `nexora-dc-sg`, default SG); `IMPLEMENTATION-GUIDE.md` §5 has the current numbers |
| Numbered vs unnumbered layout (CLAUDE.md §9/§12) | **Open decision** — see `DOCUMENTATION/repository-cleanup.md` §4. No renames done |
