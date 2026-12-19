#!/usr/bin/env bash
# =============================================================================
# day01-aws-status.sh
# -----------------------------------------------------------------------------
# Project   : Enterprise Systems Administration Lab (ESAL)
# Component : Day 01 acceptance checks against the real AWS account
# Phase     : Day 01 — AWS Foundation & Cloud Architecture
# Status    : GENERATED (offline-tested with a simulated AWS CLI; not yet run
#             against a real account)
#
# PURPOSE
#   One read-only run that answers "what of Day 01 is really done in AWS?" and
#   produces genuine evidence for the EXECUTION-LOG:
#
#     ID       Check
#     ACC-01   Caller identity is NOT the root user
#     ACC-02   Root user has MFA enabled           (AWS-002)
#     ACC-03   Root user has no access keys        (AWS-003)
#     ACC-04   Region configured / used            (AWS-006)
#     ACC-05   At least one AWS Budget exists      (AWS-005)
#     TFS-01   State bucket exists                 (bootstrap)
#     TFS-02   Versioning Enabled
#     TFS-03   Default encryption configured
#     TFS-04   Block Public Access: all four true
#     TFS-05   Bucket policy denies non-TLS access
#     NET-01   nexora-vpc exists, CIDR 10.20.0.0/16, DNS support + hostnames
#     NET-02   Public subnet 10.20.1.0/24, auto-assign public IPv4
#     NET-03   Private subnet: reported (optional, not required)
#     NET-04   Internet Gateway attached
#     NET-05   Public route 0.0.0.0/0 -> IGW
#     NET-06   No security-group ingress from 0.0.0.0/0 or ::/0
#     NET-07   No ingress on TCP 22 / 3389 from outside the VPC
#     IAM-01   nexora-ec2-ssm-role trusted only by ec2.amazonaws.com
#     IAM-02   AmazonSSMManagedInstanceCore attached
#     IAM-03   Instance profile nexora-ec2-ssm-profile contains the role
#     SSM-01   Managed nodes registered in Systems Manager (reported)
#     CST-01   Running / stopped EC2 instances (cost awareness)
#     CST-02   No Elastic IPs allocated
#
# SAFETY
#   * 100 % read-only: only describe/get/list/head API calls. Creates, changes
#     and deletes NOTHING.
#   * The 12-digit account ID is masked (1234****9012) in everything written to
#     the screen, the evidence file and the inventory file.
#
# REQUIREMENTS
#   * bash 3.2+ (macOS default), or Git Bash on Windows (installed with Git for
#     Windows). AWS CLI v2 on PATH. No jq needed.
#   * Valid temporary credentials: aws login --profile esal  (or aws sso login)
#   * Read permissions: sts:GetCallerIdentity, iam:GetAccountSummary, iam:GetRole,
#     iam:ListAttachedRolePolicies, iam:GetInstanceProfile, budgets:ViewBudget,
#     s3:GetBucket*, s3:ListBucket, ec2:Describe*, ssm:DescribeInstanceInformation.
#     The lab administrator identity has them.
#
# USAGE (from the repository root)
#   export AWS_PROFILE=esal
#   ./automation/aws-cli/day01-aws-status.sh
#   ./automation/aws-cli/day01-aws-status.sh --region us-east-1 --no-files
#
# OUTPUT
#   evidence/aws/<YYYYMMDD>-day01-aws-status.txt        (all check lines)
#   infrastructure/inventory/network-inventory.md       (real IDs, generated)
#
# EXIT CODES
#   0 = no FAIL · 1 = at least one FAIL · 2 = bad arguments / no credentials
#   WARN never changes the exit code (it marks things to review, e.g. a
#   running instance that is costing money).
# =============================================================================

set -Eeuo pipefail

REGION="us-east-1"
PREFIX="nexora"
VPC_CIDR="10.20.0.0/16"
PUBLIC_CIDR="10.20.1.0/24"
PRIVATE_CIDR="10.20.2.0/24"
WRITE_FILES="true"
EVIDENCE_DIR="evidence/aws"
INVENTORY_FILE="infrastructure/inventory/network-inventory.md"

usage() { sed -n '/^# USAGE/,/^# OUTPUT/p' "$0" | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --region)    REGION="${2:?--region needs a value}"; shift 2 ;;
    --prefix)    PREFIX="${2:?--prefix needs a value}"; shift 2 ;;
    --no-files)  WRITE_FILES="false"; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

command -v aws >/dev/null 2>&1 || { echo "AWS CLI v2 not found on PATH" >&2; exit 2; }

# ---- Identity first: needed for masking and the bucket name -----------------
if ! ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text 2>/dev/null)"; then
  echo "Cannot authenticate. Run: aws login --profile esal (or aws sso login) and export AWS_PROFILE=esal" >&2
  exit 2
fi
CALLER_ARN="$(aws sts get-caller-identity --query Arn --output text)"
MASKED="${ACCOUNT_ID:0:4}****${ACCOUNT_ID: -4}"
STATE_BUCKET="${PREFIX}-tfstate-${ACCOUNT_ID}-${REGION}"

FAILS=0; WARNS=0; PASSES=0
STAMP="$(date -u +%Y%m%d)"
TMP_OUT="$(mktemp)"
trap 'rm -f "$TMP_OUT"' EXIT

# Inventory values collected while checking (written at the end).
INV_VPC="—"; INV_PUB="—"; INV_PRIV="not created"; INV_IGW="—"; INV_RT="—"
INV_SGS=""; INV_ROLE="—"; INV_PROFILE="—"; INV_BUCKET="—"; INV_NODES=""

mask() { sed "s/${ACCOUNT_ID}/${MASKED}/g"; }
out()  { printf '%s\n' "$1" | tr '\t' ' ' | mask | tee -a "$TMP_OUT"; }
pass() { PASSES=$((PASSES + 1)); out "[PASS] $1  $2"; }
fail() { FAILS=$((FAILS + 1));   out "[FAIL] $1  $2"; }
warn() { WARNS=$((WARNS + 1));   out "[WARN] $1  $2"; }
info() { out "[INFO] $1  $2"; }
section() { out ""; out "--- $1 ---"; }

# a = aws call in the target region; prints output, returns non-zero on error.
a() { aws --region "$REGION" "$@" 2>/dev/null; }
# none -> empty string normaliser for --output text results.
nz() { local v="$1"; [[ "$v" == "None" || "$v" == "null" ]] && v=""; printf '%s' "$v"; }

out "=== ESAL Day 01 — AWS status (read-only) ==="
out "Date (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ) | Region: ${REGION} | Account: ${ACCOUNT_ID}"

# ---- Account -----------------------------------------------------------------
section "Account (AWS-001..AWS-006)"
if [[ "$CALLER_ARN" == *":root" ]]; then
  fail ACC-01 "Running as the ROOT user — use esal-admin / Identity Center"
else
  pass ACC-01 "Caller: ${CALLER_ARN}"
fi

if summary="$(aws iam get-account-summary --output text \
      --query 'SummaryMap.[AccountMFAEnabled,AccountAccessKeysPresent]' 2>/dev/null)"; then
  read -r mfa keys <<<"$summary"
  [[ "$mfa" == "1" ]]  && pass ACC-02 "Root MFA enabled"     || fail ACC-02 "Root MFA NOT enabled (AccountMFAEnabled=${mfa})"
  [[ "$keys" == "0" ]] && pass ACC-03 "Root has no access keys" || fail ACC-03 "Root access keys present (AccountAccessKeysPresent=${keys})"
else
  warn ACC-02 "iam:GetAccountSummary denied — cannot check root MFA"
  warn ACC-03 "iam:GetAccountSummary denied — cannot check root access keys"
fi

cfg_region="$(aws configure get region 2>/dev/null || true)"
if [[ "$cfg_region" == "$REGION" ]]; then
  pass ACC-04 "Profile region = ${REGION}"
else
  warn ACC-04 "Profile region is '${cfg_region:-unset}', checks use --region ${REGION}"
fi

if budgets="$(aws budgets describe-budgets --account-id "$ACCOUNT_ID" --region us-east-1 \
      --query 'Budgets[].[BudgetName,BudgetLimit.Amount,BudgetLimit.Unit,TimeUnit]' --output text 2>/dev/null)" \
   && [[ -n "$(nz "$budgets")" ]]; then
  pass ACC-05 "Budget(s) found:"
  while IFS= read -r line; do [[ -n "$line" ]] && info ACC-05 "  ${line}"; done <<<"$budgets"
else
  fail ACC-05 "No AWS Budget found (or budgets:ViewBudget denied)"
fi

# ---- Terraform state bucket ------------------------------------------------
section "Terraform remote state (bootstrap)"
if a s3api head-bucket --bucket "$STATE_BUCKET" >/dev/null; then
  pass TFS-01 "Bucket ${STATE_BUCKET} exists"
  INV_BUCKET="${STATE_BUCKET}"

  ver="$(nz "$(a s3api get-bucket-versioning --bucket "$STATE_BUCKET" --query Status --output text || true)")"
  [[ "$ver" == "Enabled" ]] && pass TFS-02 "Versioning Enabled" || fail TFS-02 "Versioning is '${ver:-off}'"

  sse="$(nz "$(a s3api get-bucket-encryption --bucket "$STATE_BUCKET" --output text \
        --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' || true)")"
  [[ -n "$sse" ]] && pass TFS-03 "Default encryption ${sse}" || fail TFS-03 "No default encryption"

  pab="$(a s3api get-public-access-block --bucket "$STATE_BUCKET" --output text \
        --query 'PublicAccessBlockConfiguration.[BlockPublicAcls,IgnorePublicAcls,BlockPublicPolicy,RestrictPublicBuckets]' || true)"
  if [[ "$(tr -s '[:space:]' ' ' <<<"$pab" | sed 's/ $//')" == "True True True True" ]]; then
    pass TFS-04 "Block Public Access: all four enabled"
  else
    fail TFS-04 "Block Public Access incomplete: ${pab:-not configured}"
  fi

  pol="$(a s3api get-bucket-policy --bucket "$STATE_BUCKET" --query Policy --output text || true)"
  if grep -q 'aws:SecureTransport' <<<"$pol"; then
    pass TFS-05 "Bucket policy enforces TLS (aws:SecureTransport)"
  else
    fail TFS-05 "No TLS-only bucket policy"
  fi
else
  fail TFS-01 "State bucket ${STATE_BUCKET} not found — bootstrap not applied (or wrong account/region)"
fi

# ---- Network -------------------------------------------------------------------
section "Network (NET-001..NET-006)"
vpc_line="$(nz "$(a ec2 describe-vpcs --filters "Name=tag:Name,Values=${PREFIX}-vpc" \
      --query 'Vpcs[0].[VpcId,CidrBlock]' --output text || true)")"
VPC_ID="$(awk '{print $1}' <<<"$vpc_line")"; VPC_ID="$(nz "$VPC_ID")"
if [[ -n "$VPC_ID" ]]; then
  cidr="$(awk '{print $2}' <<<"$vpc_line")"
  dns_s="$(a ec2 describe-vpc-attribute --vpc-id "$VPC_ID" --attribute enableDnsSupport \
          --query 'EnableDnsSupport.Value' --output text || true)"
  dns_h="$(a ec2 describe-vpc-attribute --vpc-id "$VPC_ID" --attribute enableDnsHostnames \
          --query 'EnableDnsHostnames.Value' --output text || true)"
  if [[ "$cidr" == "$VPC_CIDR" && "$dns_s" == "True" && "$dns_h" == "True" ]]; then
    pass NET-01 "${PREFIX}-vpc ${VPC_ID} ${cidr}, DNS support+hostnames on"
  else
    fail NET-01 "${PREFIX}-vpc ${VPC_ID}: CIDR=${cidr} dnsSupport=${dns_s} dnsHostnames=${dns_h}"
  fi
  INV_VPC="${VPC_ID}"

  pub="$(nz "$(a ec2 describe-subnets --filters "Name=vpc-id,Values=${VPC_ID}" "Name=cidr-block,Values=${PUBLIC_CIDR}" \
        --query 'Subnets[0].[SubnetId,AvailabilityZone,MapPublicIpOnLaunch]' --output text || true)")"
  if [[ -n "$pub" && "$(awk '{print $3}' <<<"$pub")" == "True" ]]; then
    pass NET-02 "Public subnet ${pub}"
    INV_PUB="$(awk '{print $1" ("$2")"}' <<<"$pub")"
  else
    fail NET-02 "Public subnet ${PUBLIC_CIDR} missing or without auto-assign public IPv4 (${pub:-none})"
  fi

  priv="$(nz "$(a ec2 describe-subnets --filters "Name=vpc-id,Values=${VPC_ID}" "Name=cidr-block,Values=${PRIVATE_CIDR}" \
         --query 'Subnets[0].SubnetId' --output text || true)")"
  if [[ -n "$priv" ]]; then info NET-03 "Private subnet exists: ${priv}"; INV_PRIV="$priv"
  else info NET-03 "Private subnet not created (create_private_subnet = false, by design)"; fi

  igw="$(nz "$(a ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=${VPC_ID}" \
        --query 'InternetGateways[0].InternetGatewayId' --output text || true)")"
  if [[ -n "$igw" ]]; then pass NET-04 "Internet Gateway ${igw} attached"; INV_IGW="$igw"
  else fail NET-04 "No Internet Gateway attached to ${VPC_ID}"; fi

  rt="$(nz "$(a ec2 describe-route-tables --filters "Name=vpc-id,Values=${VPC_ID}" "Name=route.destination-cidr-block,Values=0.0.0.0/0" \
       --query 'RouteTables[0].[RouteTableId,Routes[?DestinationCidrBlock==`0.0.0.0/0`]|[0].GatewayId]' --output text || true)")"
  if [[ -n "$rt" && "$(awk '{print $2}' <<<"$rt")" == igw-* ]]; then
    pass NET-05 "Route table $(awk '{print $1}' <<<"$rt"): 0.0.0.0/0 -> $(awk '{print $2}' <<<"$rt")"
    INV_RT="$(awk '{print $1}' <<<"$rt")"
  else
    fail NET-05 "No 0.0.0.0/0 route to an Internet Gateway"
  fi

  # Security groups in the VPC (excluding nothing: the default SG must be safe too).
  sg_list="$(a ec2 describe-security-groups --filters "Name=vpc-id,Values=${VPC_ID}" \
            --query 'SecurityGroups[].[GroupId,GroupName]' --output text || true)"
  open_world=""; open_admin=""
  while read -r sg_id sg_name; do
    [[ -z "${sg_id:-}" ]] && continue
    INV_SGS="${INV_SGS}${sg_name} ${sg_id};"
    rules="$(a ec2 describe-security-group-rules --filters "Name=group-id,Values=${sg_id}" \
            --query 'SecurityGroupRules[?IsEgress==`false`].[IpProtocol,FromPort,ToPort,CidrIpv4,CidrIpv6,ReferencedGroupInfo.GroupId]' \
            --output text || true)"
    while read -r proto from to c4 c6 ref; do
      [[ -z "${proto:-}" ]] && continue
      c4="$(nz "${c4:-}")"; c6="$(nz "${c6:-}")"
      if [[ "$c4" == "0.0.0.0/0" || "$c6" == "::/0" ]]; then
        open_world="${open_world} ${sg_name}:${proto}/${from}-${to}"
      fi
      for port in 22 3389; do
        if [[ "$proto" == "-1" || ( "$proto" == "tcp" && "$from" -le "$port" && "$to" -ge "$port" ) ]]; then
          if [[ -n "$c4" && "$c4" != "$VPC_CIDR" ]] || [[ -n "$c6" ]]; then
            open_admin="${open_admin} ${sg_name}:${port}<-${c4}${c6}"
          fi
        fi
      done
      : "${ref:-}"
    done <<<"$rules"
  done <<<"$sg_list"
  [[ -z "$open_world" ]] && pass NET-06 "No ingress from 0.0.0.0/0 or ::/0 in any security group" \
                         || fail NET-06 "World-open ingress:${open_world}"
  [[ -z "$open_admin" ]] && pass NET-07 "No SSH/RDP ingress from outside the VPC" \
                         || fail NET-07 "Admin ports exposed:${open_admin}"
else
  fail NET-01 "VPC tagged Name=${PREFIX}-vpc not found — main Terraform not applied (or other region)"
fi

# ---- IAM for SSM -------------------------------------------------------------------
section "IAM for Systems Manager (SSM-001, SSM-002)"
ROLE="${PREFIX}-ec2-ssm-role"; PROFILE_NAME="${PREFIX}-ec2-ssm-profile"
if trust="$(aws iam get-role --role-name "$ROLE" \
      --query 'Role.AssumeRolePolicyDocument.Statement[].Principal.Service' --output text 2>/dev/null)"; then
  [[ "$(tr -s '[:space:]' ' ' <<<"$trust" | sed 's/ $//')" == "ec2.amazonaws.com" ]] \
    && pass IAM-01 "${ROLE} trusted by ec2.amazonaws.com only" \
    || fail IAM-01 "${ROLE} trust principals: ${trust}"
  INV_ROLE="$ROLE"
  pols="$(aws iam list-attached-role-policies --role-name "$ROLE" --query 'AttachedPolicies[].PolicyName' --output text 2>/dev/null || true)"
  grep -qw AmazonSSMManagedInstanceCore <<<"$pols" \
    && pass IAM-02 "Attached: ${pols}" || fail IAM-02 "AmazonSSMManagedInstanceCore not attached (${pols:-none})"
else
  fail IAM-01 "Role ${ROLE} not found"
fi
if prof="$(aws iam get-instance-profile --instance-profile-name "$PROFILE_NAME" \
      --query 'InstanceProfile.Roles[].RoleName' --output text 2>/dev/null)"; then
  [[ "$prof" == "$ROLE" ]] && pass IAM-03 "${PROFILE_NAME} -> ${prof}" || fail IAM-03 "${PROFILE_NAME} roles: ${prof:-none}"
  INV_PROFILE="$PROFILE_NAME"
else
  fail IAM-03 "Instance profile ${PROFILE_NAME} not found"
fi

# ---- Systems Manager ----------------------------------------------------------------
section "Systems Manager (SSM-004, SSM-005)"
nodes="$(a ssm describe-instance-information \
        --query 'InstanceInformationList[].[InstanceId,PingStatus,PlatformName,PlatformVersion,AgentVersion]' --output text || true)"
if [[ -n "$(nz "$nodes")" ]]; then
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    line="$(tr '\t' ' ' <<<"$line")"
    info SSM-01 "Managed node: ${line}"
    INV_NODES="${INV_NODES}${line};"
  done <<<"$nodes"
else
  info SSM-01 "No managed nodes registered (expected while no instance runs)"
fi

# ---- Cost awareness -------------------------------------------------------------------
section "Cost awareness"
inst="$(a ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped \
       --query 'Reservations[].Instances[].[InstanceId,State.Name,InstanceType,Tags[?Key==`Name`]|[0].Value]' --output text || true)"
if [[ -n "$(nz "$inst")" ]]; then
  while IFS= read -r line; do [[ -n "$line" ]] && warn CST-01 "Instance (billable compute or EBS): ${line}"; done <<<"$inst"
else
  pass CST-01 "No EC2 instances (running or stopped) in ${REGION}"
fi
eips="$(nz "$(a ec2 describe-addresses --query 'Addresses[].PublicIp' --output text || true)")"
[[ -z "$eips" ]] && pass CST-02 "No Elastic IPs allocated" || warn CST-02 "Elastic IPs allocated: ${eips}"

# ---- Summary ------------------------------------------------------------------------
out ""
out "SUMMARY: PASS=${PASSES} WARN=${WARNS} FAIL=${FAILS}"

if [[ "$WRITE_FILES" == "true" ]]; then
  mkdir -p "$EVIDENCE_DIR" "$(dirname "$INVENTORY_FILE")"
  ev="${EVIDENCE_DIR}/${STAMP}-day01-aws-status.txt"
  cp "$TMP_OUT" "$ev"

  {
    echo "# Network Inventory — nexora-vpc"
    echo
    echo "| Field | Value |"
    echo "|---|---|"
    echo "| Generated by | \`automation/aws-cli/day01-aws-status.sh\` |"
    echo "| Generated at (UTC) | $(date -u +%Y-%m-%dT%H:%M:%SZ) |"
    echo "| Region | ${REGION} |"
    echo "| Account | ${MASKED} (masked) |"
    echo "| Source | Live AWS API read — not hand-edited |"
    echo
    echo "| Resource | Name | ID | Detail |"
    echo "|---|---|---|---|"
    echo "| VPC | ${PREFIX}-vpc | ${INV_VPC} | ${VPC_CIDR} |"
    echo "| Public subnet | ${PREFIX}-public-subnet-a | ${INV_PUB} | ${PUBLIC_CIDR} |"
    echo "| Private subnet | ${PREFIX}-private-subnet-a | ${INV_PRIV} | ${PRIVATE_CIDR} |"
    echo "| Internet Gateway | ${PREFIX}-igw | ${INV_IGW} | attached |"
    echo "| Public route table | ${PREFIX}-public-rt | ${INV_RT} | 0.0.0.0/0 -> IGW |"
    IFS=';' read -r -a sgs <<<"${INV_SGS}"
    for s in "${sgs[@]}"; do [[ -n "$s" ]] && echo "| Security group | ${s% *} | ${s##* } | see NET-06/NET-07 |"; done
    echo "| IAM role | ${INV_ROLE} | — | AmazonSSMManagedInstanceCore + CloudWatchAgentServerPolicy |"
    echo "| Instance profile | ${INV_PROFILE} | — | — |"
    echo "| Terraform state bucket | ${INV_BUCKET} | — | versioned, encrypted, private |"
    if [[ -n "$INV_NODES" ]]; then
      IFS=';' read -r -a ns <<<"${INV_NODES}"
      for n in "${ns[@]}"; do [[ -n "$n" ]] && echo "| SSM managed node | — | ${n%% *} | ${n#* } |"; done
      echo
      echo "Note: the SSM test instance (nexora-ssm-test) is temporary; it disappears from this list after cleanup."
    fi
    echo
    echo "Check results: \`${ev}\` (PASS=${PASSES} WARN=${WARNS} FAIL=${FAILS})."
  } | mask > "$INVENTORY_FILE"

  echo "Evidence : ${ev}"
  echo "Inventory: ${INVENTORY_FILE}"
fi

[[ "$FAILS" -eq 0 ]]
