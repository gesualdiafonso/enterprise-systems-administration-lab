# ESAL-DAY01-AWS — v1.0.0

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) — Nexora Technologies |
| **Phase** | Day 01 — AWS Foundation & Cloud Architecture |
| **Version** | 1.0.0 |
| **Status** | Files GENERATED · procedures NOT EXECUTED · no AWS resource created by Claude |
| **Date** | 2026-12-19 |
| **Repository baseline** | branch `day01/aws-foundation` @ `c4e6792` |

## What this package closes

The repository review of 2026-12-19 found the Day 01 Terraform code in place but these gaps:

| Gap | Delivered in this package |
|---|---|
| `check-workstation.sh` was empty; `Test-Workstation.ps1` missing (ENV-008) | Both scripts, version checks for AWS CLI ≥ 2.32.0 and Terraform ≥ 1.11 |
| No way to prove what exists in AWS (AWS-001..006, NET, IAM, bootstrap) | `day01-aws-status.sh` — 23 read-only checks, evidence file + live inventory, account ID masked |
| SSM test instance removed from `compute.tf` (SSM-004/005 impossible) | `ssm-test.tf` — isolated, toggle-controlled test instance + offline tests |
| No inventory (NET-007) | Inventory generated from the live account by the status script |
| No evidence structure, no test plan, no execution log | `evidence/`, `tests/aws/day01-test-plan.md` (27 test cases), `EXECUTION-LOG.md` |
| `claude.md` truncated and lowercase | Complete `CLAUDE.md` (project instructions v2.1.0) |
| Root `README.md` was the documentation-package README | Project README |
| Expected plan numbers in the PDF guide outdated (14) | `IMPLEMENTATION-GUIDE.md` with current numbers (33 / +3 / −3) |

## How to use

1. `REPOSITORY-INTEGRATION/copy-procedures.md` — integrate (5 minutes, with backups).
2. `IMPLEMENTATION-GUIDE.md` — Steps 1–8 to finish Day 01, starting with a read-only status run.
3. `tests/aws/day01-test-plan.md` — tick results; send evidence for the final EXECUTION-LOG.

## Contents

```text
ESAL-DAY01-AWS-v1.0.0/
├── README.md · CHANGELOG.md · FILE-INDEX.md · ARCHITECTURE.md
├── IMPLEMENTATION-GUIDE.md · EXECUTION-LOG.md
├── SOURCE/                      ← mirrors the repository root (copy 1:1)
├── AWS/budget/                  ← budget + notification JSON templates (CLI option)
├── DOCUMENTATION/repository-cleanup.md
├── TESTS/ · EVIDENCE/           ← pointers (evidence intentionally empty)
└── REPOSITORY-INTEGRATION/      ← file-mapping · copy-procedures · integration-checklist
```

## Open decision

Repository layout: `CLAUDE.md` §9/§12 describes numbered folders and `networking.tf`; the
repository uses unnumbered folders and `network.tf` + module (your choice of 2026-11-22).
See `DOCUMENTATION/repository-cleanup.md` §4. Nothing was renamed.

## Known limitations

- Terraform could not be run in the build environment (registry blocked): `fmt`, `validate`,
  `test` and `plan` are the first steps of the guide (TC-TF-01..05).
- `day01-aws-status.sh` was tested only against a simulated AWS CLI.
- `Test-Workstation.ps1` and the PowerShell copy procedure were not executed (no PowerShell).
