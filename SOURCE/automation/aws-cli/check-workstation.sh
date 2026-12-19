#!/usr/bin/env bash
# =============================================================================
# check-workstation.sh
# -----------------------------------------------------------------------------
# Project   : Enterprise Systems Administration Lab (ESAL)
# Component : Workstation readiness (macOS / Linux)
# Phase     : Day 01 — AWS Foundation & Cloud Architecture (ENV-008)
# Status    : Generated (not yet executed by the user)
#
# PURPOSE
#   Verifies that an administration workstation has every tool required by the
#   project and, optionally, that it can authenticate to AWS and read the
#   public SSM parameters that point to the official Windows/Ubuntu AMIs.
#
# WHAT IT CHECKS
#   Local tools ............ aws (v2), session-manager-plugin, terraform (>=1.11),
#                            git, python3 (>=3.10). AWS CLI must be >= 2.32.0 (aws login).
#   AWS (with --profile) ... sts get-caller-identity (and that it is NOT root),
#                            configured region, AMI SSM parameters resolve.
#
# SAFETY
#   * 100 % read-only. It never creates, changes or deletes anything in AWS.
#   * The AWS account ID is masked in the output so the result can be stored as
#     evidence in a public repository.
#
# REQUIREMENTS
#   bash 3.2+ (macOS default is fine). AWS checks need valid credentials, e.g.
#   after `aws login --profile esal` or `aws sso login --profile esal`.
#   IAM permissions for the AWS checks: sts:GetCallerIdentity, ssm:GetParameter
#   on the public /aws/service/* parameters.
#
# USAGE
#   ./check-workstation.sh                     # local tools only
#   ./check-workstation.sh --profile esal      # tools + AWS checks
#   ./check-workstation.sh --profile esal --region us-east-1
#
#   Save evidence (account ID already masked):
#   ./check-workstation.sh --profile esal | tee ../../evidence/test-results/$(date +%Y%m%d)-day01-workstation-macos.txt
#
# EXIT CODES
#   0 = all checks passed · 1 = at least one check failed · 2 = bad arguments
#
# EXPECTED RESULT
#   Every line shows [PASS]; final line "RESULT: READY".
# =============================================================================

set -euo pipefail

# ---- Minimum versions required by the project (see CLAUDE.md §3) -----------
readonly MIN_TERRAFORM="1.11.0"   # S3 native state locking (use_lockfile) is GA
readonly MIN_AWSCLI="2.32.0"      # first release with `aws login`
readonly MIN_PYTHON="3.10.0"
readonly AMI_PARAM_WINDOWS="/aws/service/ami-windows-latest/Windows_Server-2022-English-Full-Base"
readonly AMI_PARAM_UBUNTU="/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"

PROFILE=""
REGION=""
FAILURES=0

# ---- Output helpers ---------------------------------------------------------
pass() { printf '[PASS] %s\n' "$1"; }
fail() { printf '[FAIL] %s\n' "$1"; FAILURES=$((FAILURES + 1)); }
info() { printf '[INFO] %s\n' "$1"; }

usage() {
  sed -n '/^# USAGE/,/^# EXIT CODES/p' "$0" | sed 's/^# \{0,1\}//'
}

# ---- Argument parsing -------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE="${2:-}"; shift 2 ;;
    --region)  REGION="${2:-}";  shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

# version_ge A B -> true if version A >= version B (pure bash, no sort -V needed,
# because macOS' BSD sort does not support -V).
version_ge() {
  local -a a b
  local i
  IFS=. read -r -a a <<<"$1"
  IFS=. read -r -a b <<<"$2"
  for i in 0 1 2; do
    local x="${a[i]:-0}" y="${b[i]:-0}"
    x="${x%%[!0-9]*}"; y="${y%%[!0-9]*}"   # strip suffixes like "-beta"
    x="${x:-0}"; y="${y:-0}"
    if (( 10#$x > 10#$y )); then return 0; fi
    if (( 10#$x < 10#$y )); then return 1; fi
  done
  return 0
}

# mask_account 123456789012 -> 1234****9012 (safe for public evidence)
mask_account() { local id="$1"; printf '%s****%s' "${id:0:4}" "${id: -4}"; }

echo "=== ESAL Day 01 — Workstation readiness check ==="
echo "Host: $(uname -s) $(uname -r) | Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo

# ---- 1. Local tools ---------------------------------------------------------
echo "--- Local tools ---"

if command -v aws >/dev/null 2>&1; then
  aws_ver="$(aws --version 2>&1 | awk '{print $1}' | cut -d/ -f2)"
  if [[ "$aws_ver" == 2.* ]] && version_ge "$aws_ver" "$MIN_AWSCLI"; then pass "AWS CLI v$aws_ver (>= $MIN_AWSCLI)"
  else fail "AWS CLI v$aws_ver found — v2 >= $MIN_AWSCLI is required (aws login)"; fi
else
  fail "AWS CLI not found (install v2)"
fi

if command -v session-manager-plugin >/dev/null 2>&1; then
  pass "Session Manager plugin $(session-manager-plugin --version 2>/dev/null || echo '(version unknown)')"
else
  fail "Session Manager plugin not found (required for aws ssm start-session)"
fi

if command -v terraform >/dev/null 2>&1; then
  tf_ver="$(terraform version | head -n1 | sed -E 's/^Terraform v//')"
  if version_ge "$tf_ver" "$MIN_TERRAFORM"; then pass "Terraform v$tf_ver (>= $MIN_TERRAFORM)"
  else fail "Terraform v$tf_ver is older than $MIN_TERRAFORM"; fi
else
  fail "Terraform not found"
fi

if command -v git >/dev/null 2>&1; then
  pass "$(git --version)"
  [[ -n "$(git config --global user.name || true)" ]] \
    && pass "git user.name configured" \
    || fail "git user.name not configured (git config --global user.name \"...\")"
else
  fail "Git not found"
fi

if command -v python3 >/dev/null 2>&1; then
  py_ver="$(python3 -c 'import platform; print(platform.python_version())')"
  if version_ge "$py_ver" "$MIN_PYTHON"; then pass "Python $py_ver (>= $MIN_PYTHON)"
  else fail "Python $py_ver is older than $MIN_PYTHON"; fi
else
  fail "python3 not found"
fi

# ---- 2. AWS checks (only when a profile is given) ---------------------------
if [[ -n "$PROFILE" ]]; then
  echo
  echo "--- AWS (profile: $PROFILE) ---"
  aws_args=(--profile "$PROFILE")
  [[ -n "$REGION" ]] && aws_args+=(--region "$REGION")

  # Identity: proves credentials work. ARN is printed with the account masked.
  if ident="$(aws sts get-caller-identity "${aws_args[@]}" --output text \
                --query '[Account,Arn]' 2>&1)"; then
    acct="$(awk '{print $1}' <<<"$ident")"
    arn="$(awk '{print $2}' <<<"$ident")"
    pass "Authenticated as ${arn//$acct/$(mask_account "$acct")}"
    if [[ "$arn" == *":root" ]]; then
      fail "Using the ROOT user — create an admin identity (Identity Center / IAM) instead"
    else
      pass "Not using the root user"
    fi
  else
    fail "Cannot authenticate: $(head -n1 <<<"$ident") — try: aws login --profile $PROFILE (or aws sso login)"
  fi

  # Region: an explicit --region wins; otherwise the profile's configured region.
  eff_region="${REGION:-$(aws configure get region --profile "$PROFILE" || true)}"
  if [[ -n "$eff_region" ]]; then pass "Region: $eff_region"
  else fail "No region configured for profile $PROFILE (aws configure set region <r> --profile $PROFILE)"; fi

  # Official AMIs exist in this region (Windows Server 2022 and Ubuntu 24.04).
  for param in "$AMI_PARAM_WINDOWS" "$AMI_PARAM_UBUNTU"; do
    if ami="$(aws ssm get-parameter "${aws_args[@]}" --name "$param" \
                --query 'Parameter.Value' --output text 2>/dev/null)"; then
      pass "AMI resolved: ${param##*/aws/service/} -> $ami"
    else
      fail "Could not resolve SSM parameter $param"
    fi
  done
else
  echo
  info "AWS checks skipped (run with --profile <name> after 'aws login' / 'aws sso login')."
fi

# ---- 3. Summary ---------------------------------------------------------------
echo
if (( FAILURES == 0 )); then
  echo "RESULT: READY"
  exit 0
else
  echo "RESULT: NOT READY ($FAILURES check(s) failed)"
  exit 1
fi
