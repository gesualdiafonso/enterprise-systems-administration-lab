# Integration Checklist — ESAL-DAY01-AWS-v1.0.0

## Before copying
- [ ] Package extracted; `SOURCE/` present.
- [ ] On branch `day01/aws-foundation`, `git pull` done, working tree clean.

## Copy
- [ ] `README.md` and `claude.md` backed up (`*.day01.bak`).
- [ ] `git mv -f claude.md CLAUDE.md` done.
- [ ] Copy loop finished with **0 SKIPPED**.
- [ ] Shell scripts executable (`chmod +x` / `git update-index --chmod=+x`).
- [ ] `git status` matches `copy-procedures.md` §5.

## Review (human)
- [ ] `CLAUDE.md` is complete (ends with section 20 "FINAL DIRECTIVE").
- [ ] New `README.md` accepted.
- [ ] `ssm-test.tf` read: dedicated SG, egress 443 only, no key pair, IMDSv2, toggle default `false`.
- [ ] Open decision answered: repository layout (`DOCUMENTATION/repository-cleanup.md` §4).
- [ ] Clean-up decisions taken for package-only files and the 3 superseded empty files.

## Commit
- [ ] No secrets, state, plans, `backend.hcl` or `terraform.tfvars` staged.
- [ ] Commit created on `day01/aws-foundation` (owner's decision); push when ready.
- [ ] Merge into `main` only after Day 01 is VALIDATED (pull request recommended).

## Then
- [ ] Continue with `IMPLEMENTATION-GUIDE.md` Step 1.
