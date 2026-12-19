# Copy Procedures — ESAL-DAY01-AWS-v1.0.0

| Field | Value |
|---|---|
| **Project** | Enterprise Systems Administration Lab (ESAL) |
| **Executed by** | Project owner (Claude does not modify the repository) |
| **Safety** | Adds new files; replaces only the 3 files listed in `file-mapping.md` §1, after backing them up |

## 1. Prepare

```bash
cd <path-to>/enterprise-systems-administration-lab
git switch day01/aws-foundation              # the Day 01 branch already on GitHub
git pull
git status                                   # must be clean; commit or stash first
PKG="<path-to>/ESAL-DAY01-AWS-v1.0.0/SOURCE"  # extracted package
```

```powershell
Set-Location <path-to>\enterprise-systems-administration-lab
git switch day01/aws-foundation
git pull
git status
$PKG = "<path-to>\ESAL-DAY01-AWS-v1.0.0\SOURCE"
```

## 2. Back up the two files with content that will be replaced

```bash
cp README.md README.md.day01.bak
[ -f claude.md ] && cp claude.md claude.md.day01.bak
```

```powershell
Copy-Item README.md README.md.day01.bak
if (Test-Path claude.md) { Copy-Item claude.md claude.md.day01.bak }
```

`*.bak` files are git-ignored. Delete them once you are happy with the result.

## 3. Rename `claude.md` → `CLAUDE.md` in Git (both systems)

```bash
git mv -f claude.md CLAUDE.md
```

On macOS and Windows the filesystem is case-insensitive; `git mv -f` is the reliable way to
record the case change. If `claude.md` is not tracked, skip this step.

## 4. Copy the files

Only absent or empty destinations are written, plus the three approved replacements.

```bash
APPROVED="CLAUDE.md README.md automation/aws-cli/check-workstation.sh"
( cd "$PKG" && find . -type f | sed 's#^\./##' ) | while read -r f; do
  if [ -s "$f" ] && ! printf ' %s ' $APPROVED | grep -q " $f "; then
    echo "SKIPPED (has content): $f"
  else
    mkdir -p "$(dirname "$f")" && cp "$PKG/$f" "$f" && echo "copied  $f"
  fi
done
chmod +x automation/aws-cli/*.sh
```

```powershell
$approved = @("CLAUDE.md", "README.md", "automation/aws-cli/check-workstation.sh")
Get-ChildItem -Path $PKG -Recurse -File -Force | ForEach-Object {
    $rel  = $_.FullName.Substring($PKG.Length + 1).Replace("\", "/")
    $dest = Join-Path (Get-Location) $rel
    if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 0) -and ($approved -notcontains $rel)) {
        "SKIPPED (has content): $rel"
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
        Copy-Item -Path $_.FullName -Destination $dest -Force
        "copied  $rel"
    }
}
# Executable bit for the shell scripts (Windows checkouts do not keep it):
git add automation/aws-cli/*.sh
git update-index --chmod=+x automation/aws-cli/check-workstation.sh automation/aws-cli/day01-aws-status.sh
```

## 5. Review

```bash
git status
git diff --stat --cached; git diff --stat
```

Expected:

- `claude.md` → `CLAUDE.md`: Git shows a **rename** or, because the content changes a lot, `deleted: claude.md` + `new file: CLAUDE.md` — both are correct
- modified: `README.md`, `automation/aws-cli/check-workstation.sh`
- new: `Test-Workstation.ps1`, `day01-aws-status.sh`, `ssm-test.tf`, `tests/ssm_test.tftest.hcl`,
  `infrastructure/inventory/README.md`, `evidence/README.md`, 3 × `.gitkeep`,
  `tests/aws/day01-test-plan.md`
- **0** lines `SKIPPED`
- no `.bak`, `.tfstate`, `.tfplan`, `terraform.tfvars` or `backend.hcl` in `git status`

Then: `git add -A && git commit -m "feat(day01): SSM test, AWS status checks, test plan, restored CLAUDE.md"`
(your decision), and continue with `IMPLEMENTATION-GUIDE.md` Step 1.

## 6. Dry-run record (performed by Claude)

The bash procedure of §2–§5 was executed on a **throwaway copy** of the uploaded repository
(branch `day01/aws-foundation` @ `c4e6792`). Result recorded in `EXECUTION-LOG.md` §A.3 and
summarised here:

| Check | Result |
|---|---|
| Files copied | 13 |
| Files skipped | 0 |
| `git status` (after `git add -A`) | `D claude.md` + `A CLAUDE.md`, 2 modified (`README.md`, `check-workstation.sh`), 11 other new files |
| Backups | `README.md.day01.bak`, `claude.md.day01.bak` present and git-ignored |
| Executable bit | `100755` in the Git index for `check-workstation.sh` and `day01-aws-status.sh` |

The PowerShell variant was **not executed** (no PowerShell in the build environment).
