param(
    [ValidateSet("Patch", "Build")]
    [string]$Mode = "Patch"
)

$ErrorActionPreference = "Stop"
$branch = "engineering/reproducible-servo-build"

$gitExe = (Get-Command git.exe -ErrorAction Stop).Source

function Invoke-Git {
    param([string[]]$GitArgs)

    $result = & $gitExe @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Git failed: git $($GitArgs -join ' ')"
    }
    return $result
}

$root = (Invoke-Git @("rev-parse", "--show-toplevel") | Select-Object -First 1).Trim()
Set-Location $root

$currentBranch = (Invoke-Git @("branch", "--show-current") | Select-Object -First 1).Trim()
if ($currentBranch -ne $branch) {
    throw "Wrong branch: $currentBranch. Expected: $branch"
}

Invoke-Git @("fetch", "origin", $branch) | Out-Null

$counts = (Invoke-Git @("rev-list", "--left-right", "--count", "HEAD...origin/$branch") | Select-Object -First 1).Trim().Split()
$ahead = [int]$counts[0]
$behind = [int]$counts[1]

if ($behind -gt 0) {
    throw "GitHub has $behind commit(s) missing locally. Stopped safely."
}

if ($Mode -eq "Patch") {
    $status = Invoke-Git @("status", "--short")

    if (-not $status) {
        Write-Host "No changes to synchronise."
        exit 0
    }

    Write-Host "`nChanges to synchronise:"
    $status | ForEach-Object { Write-Host $_ }

    $confirm = Read-Host "`nCommit and push these changes? Type YES"
    if ($confirm -cne "YES") {
        Write-Host "Cancelled. No changes committed."
        exit 0
    }

    Invoke-Git @("add", "-A") | Out-Null

    Write-Host "`nStaged changes:"
    Invoke-Git @("diff", "--cached", "--stat")

    $message = Read-Host "`nCommit message"
    if ([string]::IsNullOrWhiteSpace($message)) {
        throw "Commit message cannot be empty."
    }

    Invoke-Git @("commit", "-m", $message) | Out-Null
    Invoke-Git @("push", "origin", "HEAD:refs/heads/$branch") | Out-Null

    Write-Host "`nPATCH SYNCHRONISED"
    Invoke-Git @("rev-parse", "HEAD")
}
else {
    $status = Invoke-Git @("status", "--porcelain")

    if ($status) {
        throw "Working tree is not clean. Synchronise changes first."
    }

    if ($ahead -ne 0 -or $behind -ne 0) {
        throw "Local branch and GitHub are not identical."
    }

    $hash = (Invoke-Git @("rev-parse", "--short", "HEAD") | Select-Object -First 1).Trim()
    $tag = "shinobi-build-$((Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss'))"

    Invoke-Git @("tag", "-a", $tag, "-m", "Successful Shinobi build for commit $hash") | Out-Null
    Invoke-Git @("push", "origin", $tag) | Out-Null

    Write-Host "`nBUILD CHECKPOINT RECORDED"
    Write-Host "Commit: $hash"
    Write-Host "Tag: $tag"
}
