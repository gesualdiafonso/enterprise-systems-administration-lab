# Evidence

Genuine, sanitised outputs of executed procedures. Nothing in this folder is written by hand
or generated without running the corresponding command.

## Layout

| Folder | Content |
|---|---|
| `aws/` | AWS API outputs (e.g. `day01-aws-status.sh` results, SSM checks) |
| `test-results/` | Workstation checks, Terraform fmt/validate/test/plan outputs |
| `screenshots/` | Console screenshots only when no command can show the result |
| `architecture/`, `windows/`, `linux/` | Later phases |

## Naming

`YYYYMMDD-dayNN-<TEST-OR-TASK-ID>-<short-description>.<ext>`
Example: `20261220-day01-TC-SSM-03-session.txt`

## Sanitisation rules (mandatory before commit)

1. Mask the AWS account ID: `1234****9012` (`day01-aws-status.sh` and the workstation checks do this automatically).
2. No access keys, session tokens, passwords, private keys, personal emails or phone numbers.
3. No public IP addresses of instances; no billing or payment details in screenshots.
4. Terraform plans may be saved as **text** (`terraform show -no-color day01.tfplan > ….txt`) after review — never the binary `.tfplan`.
