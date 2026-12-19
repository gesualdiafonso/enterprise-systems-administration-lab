# Repository Clean-up and Open Decisions (Day 01)

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Status** | PROPOSED — owner decisions; nothing here is applied automatically |
| **Last updated** | 2026-12-19 |

## 1. Files that should leave the repository root (owner decision)

These files were delivered as **package-only** documents of `ESAL-DOCUMENTATION-FOUNDATION-v1.0.0`
and ended up in the repository root. They describe the package, not the project.

| File | Recommendation |
|---|---|
| `CHANGELOG.md` | Remove, or rewrite as the project changelog |
| `FILE-INDEX.md` | Remove |
| `IMPLEMENTATION-GUIDE.md` | Remove |
| `DOCUMENTATION-VALIDATION.md` | Remove (or move under `docs/` as a historical QA record) |
| `REPOSITORY-INTEGRATION/` | Remove |
| `README.md` | Replaced by the project README in this package (old content backed up by the copy procedure) |

## 2. Superseded empty files (0 bytes)

| File | Superseded by |
|---|---|
| `docs/architecture/infrastructure-diagrama.md` | `docs/architecture/infrastructure-diagram.md` |
| `docs/networking/user-groups.md` | `docs/networking/users-groups.md` |
| `docs/security/secutiry-baseline.md` | `docs/security/security-baseline.md` |

## 3. Local-only files

`.DS_Store` files and the `.terraform/` folders are present in the uploaded ZIP but are **not
tracked** by Git (verified with `git ls-files` on `c4e6792`). Nothing to do.

## 3b. Branch

All Day 01/Day 02 work is on `day01/aws-foundation` (pushed, not merged). Recommended: merge
into `main` through a pull request once Day 01 is VALIDATED. Day 02 code already on the branch
stays inactive (`create_dc = false`, `enable_ad_dhcp_options = false`).

## 4. Open decision — repository structure (needs your answer)

The current `CLAUDE.md` (project instructions v2.1.0, §9 and §12) defines a **numbered** layout
(`docs/01-project-brief.md`, `docs/02-architecture/`, … and `networking.tf`, `main.tf`,
`monitoring.tf`). The repository uses the **unnumbered** layout you chose on 2026-11-22
(`docs/architecture/`, `docs/networking/`, …) and `network.tf` + `modules/network/`.

| Option | Effect |
|---|---|
| A. Keep the repository layout | Update CLAUDE.md §9/§12 (and the claude.ai project instructions) to match the repository |
| B. Adopt the numbered layout | Rename folders/files in a dedicated commit; update all relative links |

Until decided, Claude Code will see a conflict between CLAUDE.md and the repository. No file was
renamed in this package.

## 5. Documentation drift to fix on Day 04

| Document | Drift |
|---|---|
| `docs/networking/security-groups.md` §7 | Proposes AD rules from `nexora-lnx-sg`; the code (`security.tf`) allows AD/DNS from the VPC CIDR and adds HTTP/KMS/DNS egress rules |
| `docs/cloud/systems-manager.md` | Should reference `ssm-test.tf` as the Day 01 validation path |
