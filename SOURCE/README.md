# Enterprise Systems Administration Lab

> Enterprise-style infrastructure for the fictional company **Nexora Technologies**, hosted
> entirely on **AWS**, provisioned with **Terraform** and administered through
> **AWS Systems Manager** — an academic infrastructure-engineering and portfolio project.

| Item | Value |
|---|---|
| Project version | 2.1.0 (AWS-only architecture) |
| Current phase | **Day 01 — AWS Foundation & Cloud Architecture (in progress)** |
| Region (initial target) | `us-east-1` |
| Domain (planned) | `nexora.local` |
| Status | Code and documentation GENERATED; AWS state is verified only by evidence in [`evidence/`](evidence/) |

## Architecture

```mermaid
flowchart LR
    ws["Admin workstations<br/>Windows / macOS"]
    subgraph AWS["AWS account - us-east-1"]
        subgraph VPC["nexora-vpc 10.20.0.0/16"]
            subgraph PUB["nexora-public-subnet-a 10.20.1.0/24"]
                DC["NX-DC01 (planned)<br/>Windows Server 2022<br/>AD DS - DNS - GPO"]
                LNX["NX-LNX01 (planned)<br/>Ubuntu 24.04<br/>Nginx - MariaDB"]
            end
            PRIV["10.20.2.0/24<br/>reserved - not created"]
        end
        SSM["AWS Systems Manager"]
        CW["Amazon CloudWatch"]
        S3["S3 - Terraform state<br/>versioned - encrypted - lockfile"]
    end
    ws -->|"HTTPS: Terraform / AWS CLI"| S3
    ws -->|"Session Manager"| SSM
    DC -->|"outbound HTTPS"| SSM
    LNX -->|"outbound HTTPS"| SSM
    DC --> CW
    LNX --> CW
```

Key rules: **no inbound SSH (22) or RDP (3389) from the Internet**, administration only through
Systems Manager, no NAT Gateway, temporary credentials only, Terraform state never in Git.

Details: [`docs/architecture/`](docs/architecture/) · [`docs/cloud/`](docs/cloud/) ·
[`docs/networking/`](docs/networking/) · [`docs/security/`](docs/security/)

## Repository layout

| Path | Content |
|---|---|
| `CLAUDE.md` | Permanent project context for Claude Code |
| `docs/` | Architecture, networking, Active Directory, security and cloud design |
| `infrastructure/terraform/` | Terraform: `bootstrap/` (state bucket), network module, security, IAM, compute, tests |
| `infrastructure/inventory/` | Inventory generated from the live AWS account |
| `infrastructure/diagrams/` | Mermaid diagram sources |
| `automation/aws-cli/` | Workstation checks, Day 01 AWS status check, Day 02 helpers |
| `automation/powershell/` | Active Directory automation (Day 02) |
| `tests/` | Test plans and cases |
| `evidence/` | Sanitised execution evidence (account IDs masked) |

## Getting started (workstation)

```bash
# 1. Tools check (macOS / Linux / Git Bash)
./automation/aws-cli/check-workstation.sh --profile esal --region us-east-1
# Windows PowerShell: .\automation\aws-cli\Test-Workstation.ps1 -ProfileName esal -Region us-east-1

# 2. Temporary AWS credentials (no access keys)
aws login --profile esal            # or: aws sso login --profile esal
export AWS_PROFILE=esal             # PowerShell: $env:AWS_PROFILE = "esal"

# 3. Read-only status of Day 01 in AWS (writes evidence + inventory)
./automation/aws-cli/day01-aws-status.sh

# 4. Terraform (plan is always reviewed before apply)
cd infrastructure/terraform
terraform init -backend-config=backend.hcl
terraform test
terraform plan -out=day01.tfplan
```

## Roadmap

| Day | Phase | Status |
|---|---|---|
| 01 | AWS Foundation & Cloud Architecture | In progress — see `tests/aws/day01-test-plan.md` |
| 02 | Windows Server & Active Directory | Code generated, not executed |
| 03 | Linux Server & Enterprise Services | Planned |
| 04 | Cloud Networking & Security | Planned |
| 05 | AWS Infrastructure as Code | Planned |
| 06 | Automation & Monitoring | Planned |
| 07 | Testing, Recovery & Portfolio | Planned |

Statuses change only with evidence. A generated script is not an executed script, and a
Terraform plan is not a deployed infrastructure.

## Security

No credentials, keys, passwords, Terraform state or plans are stored in this repository
(see [`.gitignore`](.gitignore)). Lab passwords are designed to be stored in SSM Parameter Store
(SecureString) by `automation/aws-cli/set-lab-secrets.sh` (Day 02).

## License

MIT — see [`LICENSE`](LICENSE).
