# Tests — ESAL-DAY01-AWS-v1.0.0

The Day 01 test plan and test cases live in the repository file
`SOURCE/tests/aws/day01-test-plan.md` (destination: `tests/aws/day01-test-plan.md`).

| Test type | Location | Status |
|---|---|---|
| Acceptance test cases (27) | `tests/aws/day01-test-plan.md` | NOT EXECUTED |
| Terraform offline tests | `infrastructure/terraform/tests/offline.tftest.hcl` (existing) + `ssm_test.tftest.hcl` (new) | NOT EXECUTED (`terraform test`) |
| Live AWS checks | `automation/aws-cli/day01-aws-status.sh` (23 check IDs) | Offline-tested with a simulated AWS CLI only |

Results are recorded in the repository (`tests/aws/day01-test-plan.md`, `evidence/`) and in
`EXECUTION-LOG.md` — never in this package folder.
