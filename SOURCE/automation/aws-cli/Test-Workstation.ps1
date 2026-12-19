<#
.SYNOPSIS
    Verifies that a Windows administration workstation is ready for the ESAL project.

.DESCRIPTION
    Read-only readiness check for the Enterprise Systems Administration Lab.

    Local tools checked:
      - AWS CLI (version 2, >= 2.32.0 for 'aws login')
      - Session Manager plugin (needed by 'aws ssm start-session')
      - Terraform (>= 1.11.0, S3 native state locking is GA)
      - Git (and global user.name)
      - Python (>= 3.10)
      - PowerShell (7+ recommended; 5.1 tolerated with a warning)

    AWS checks (only when -ProfileName is supplied):
      - sts get-caller-identity works and the identity is NOT the root user
      - a region is configured
      - the public SSM parameters for the Windows Server 2022 and Ubuntu 24.04
        AMIs resolve in that region

    The AWS account ID is masked (e.g. 1234****9012) so the output can be saved
    as evidence in a public repository.

.PARAMETER ProfileName
    Optional AWS CLI profile (e.g. 'esal'). When omitted, AWS checks are skipped.

.PARAMETER Region
    Optional AWS region override (e.g. 'us-east-1'). Defaults to the profile's region.

.PRE-REQUISITES
    - Windows PowerShell 5.1 or PowerShell 7+.
    - For AWS checks: valid credentials, e.g. after 'aws login --profile esal' or 'aws sso login --profile esal'.
    - IAM permissions: sts:GetCallerIdentity, ssm:GetParameter on /aws/service/*.

.EXAMPLE
    .\Test-Workstation.ps1
    Checks local tools only.

.EXAMPLE
    .\Test-Workstation.ps1 -ProfileName esal -Region us-east-1 |
        Tee-Object -FilePath "..\..\evidence\test-results\$(Get-Date -Format yyyyMMdd)-day01-workstation-windows.txt"
    Full check, saving the output as evidence.

.OUTPUTS
    Console lines prefixed with [PASS]/[FAIL]/[INFO] and a final RESULT line.
    Exit code 0 = READY, 1 = NOT READY.

.NOTES
    Project   : Enterprise Systems Administration Lab
    Component : Workstation readiness (Windows)
    Phase     : Day 01 — AWS Foundation & Cloud Architecture (ENV-008)
    Status    : Generated (not yet executed by the user)
    Security  : Makes no changes locally or in AWS. Never prints secrets.
    If script execution is blocked, run for the current session only:
        Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#>

[CmdletBinding()]
param(
    [string]$ProfileName,
    [string]$Region
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Project minimums (see CLAUDE.md section 3) -------------------------------
$MinTerraform = [version]'1.11.0'
$MinAwsCli    = [version]'2.32.0'   # first release with 'aws login'
$MinPython    = [version]'3.10.0'
$AmiParams    = @(
    '/aws/service/ami-windows-latest/Windows_Server-2022-English-Full-Base',
    '/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id'
)

$script:Failures = 0

# --- Output helpers -------------------------------------------------------------
function Write-Pass([string]$Message) { Write-Output "[PASS] $Message" }
function Write-Fail([string]$Message) { Write-Output "[FAIL] $Message"; $script:Failures++ }
function Write-Info([string]$Message) { Write-Output "[INFO] $Message" }

function Test-Command([string]$Name) {
    # Returns $true when an executable is reachable through PATH.
    return [bool](Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

function ConvertTo-Version([string]$Text) {
    # Extracts the first "x.y.z" (or "x.y") found in a string and casts it to [version].
    if ($Text -match '(\d+\.\d+(\.\d+)?)') { return [version]$Matches[1] }
    return $null
}

function Get-MaskedAccount([string]$AccountId) {
    # 123456789012 -> 1234****9012 so evidence can be published safely.
    if ($AccountId.Length -lt 8) { return '****' }
    return '{0}****{1}' -f $AccountId.Substring(0, 4), $AccountId.Substring($AccountId.Length - 4)
}

Write-Output '=== ESAL Day 01 — Workstation readiness check (Windows) ==='
Write-Output ("Host: {0} | PowerShell {1} | Date: {2}" -f $env:COMPUTERNAME,
    $PSVersionTable.PSVersion, (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'))
Write-Output ''

# --- 1. Local tools -------------------------------------------------------------
Write-Output '--- Local tools ---'

if ($PSVersionTable.PSVersion.Major -ge 7) {
    Write-Pass "PowerShell $($PSVersionTable.PSVersion)"
} else {
    Write-Info "PowerShell $($PSVersionTable.PSVersion) — PowerShell 7 is recommended (winget install Microsoft.PowerShell)"
}

if (Test-Command 'aws') {
    # 'aws --version' prints e.g. "aws-cli/2.x.y Python/3.x Windows/10 ..."
    $awsVer = ConvertTo-Version ((& aws --version 2>&1) | Out-String)
    if ($awsVer -and $awsVer.Major -eq 2 -and $awsVer -ge $MinAwsCli) { Write-Pass "AWS CLI v$awsVer (>= $MinAwsCli)" }
    else { Write-Fail "AWS CLI v$awsVer found — v2 >= $MinAwsCli is required (aws login)" }
} else {
    Write-Fail 'AWS CLI not found (winget install Amazon.AWSCLI)'
}

if (Test-Command 'session-manager-plugin') {
    Write-Pass 'Session Manager plugin found'
} else {
    Write-Fail 'Session Manager plugin not found (required for aws ssm start-session)'
}

if (Test-Command 'terraform') {
    $tfVer = ConvertTo-Version ((& terraform version | Select-Object -First 1) | Out-String)
    if ($tfVer -and $tfVer -ge $MinTerraform) { Write-Pass "Terraform v$tfVer (>= $MinTerraform)" }
    else { Write-Fail "Terraform v$tfVer is older than $MinTerraform" }
} else {
    Write-Fail 'Terraform not found (winget install Hashicorp.Terraform)'
}

if (Test-Command 'git') {
    Write-Pass ((& git --version) | Out-String).Trim()
    $gitUser = (& git config --global user.name 2>$null)
    if ($gitUser) { Write-Pass 'git user.name configured' }
    else { Write-Fail 'git user.name not configured (git config --global user.name "...")' }
} else {
    Write-Fail 'Git not found (winget install Git.Git)'
}

# On Windows the interpreter is usually 'python' (or the 'py' launcher).
$pythonCmd = @('python', 'py', 'python3') | Where-Object { Test-Command $_ } | Select-Object -First 1
if ($pythonCmd) {
    $pyVer = ConvertTo-Version ((& $pythonCmd --version 2>&1) | Out-String)
    if ($pyVer -and $pyVer -ge $MinPython) { Write-Pass "Python $pyVer (>= $MinPython) via '$pythonCmd'" }
    else { Write-Fail "Python $pyVer is older than $MinPython" }
} else {
    Write-Fail 'Python not found (winget install Python.Python.3.12)'
}

# --- 2. AWS checks ----------------------------------------------------------------
Write-Output ''
if ($ProfileName) {
    Write-Output "--- AWS (profile: $ProfileName) ---"
    $awsArgs = @('--profile', $ProfileName)
    if ($Region) { $awsArgs += @('--region', $Region) }

    # Native commands do not throw on non-zero exit codes, so $LASTEXITCODE is checked.
    $ident = & aws sts get-caller-identity @awsArgs --output json 2>&1
    if ($LASTEXITCODE -eq 0) {
        $id     = ($ident | Out-String) | ConvertFrom-Json
        $masked = Get-MaskedAccount $id.Account
        Write-Pass ("Authenticated as {0}" -f ($id.Arn -replace $id.Account, $masked))
        if ($id.Arn -like '*:root') {
            Write-Fail 'Using the ROOT user — create an admin identity (Identity Center / IAM) instead'
        } else {
            Write-Pass 'Not using the root user'
        }
    } else {
        Write-Fail ("Cannot authenticate — try: aws login --profile {0} (or aws sso login)" -f $ProfileName)
    }

    $effRegion = $Region
    if (-not $effRegion) { $effRegion = (& aws configure get region --profile $ProfileName 2>$null) }
    if ($effRegion) { Write-Pass "Region: $effRegion" }
    else { Write-Fail "No region configured for profile $ProfileName" }

    foreach ($param in $AmiParams) {
        $ami = & aws ssm get-parameter @awsArgs --name $param --query 'Parameter.Value' --output text 2>$null
        if ($LASTEXITCODE -eq 0 -and $ami) {
            Write-Pass ("AMI resolved: {0} -> {1}" -f ($param -replace '^/aws/service/', ''), $ami)
        } else {
            Write-Fail "Could not resolve SSM parameter $param"
        }
    }
} else {
    Write-Info "AWS checks skipped (run with -ProfileName <name> after 'aws login' / 'aws sso login')."
}

# --- 3. Summary -------------------------------------------------------------------
Write-Output ''
if ($script:Failures -eq 0) {
    Write-Output 'RESULT: READY'
    exit 0
} else {
    Write-Output "RESULT: NOT READY ($($script:Failures) check(s) failed)"
    exit 1
}
