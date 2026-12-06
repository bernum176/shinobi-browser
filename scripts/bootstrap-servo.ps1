[CmdletBinding()]
param(
    [switch]$Build
)

$ErrorActionPreference = "Stop"

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ServoPath = Join-Path $ProjectRoot "engine\servo"
$PatchPath = Join-Path $ProjectRoot "patches\servo-shinobi.patch"
$ExpectedServoCommit = "207fbb4363ef5dc0b73743308e431ae2980f9aff"

function Invoke-Git {
    param([string[]]$GitArgs)

    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed: git $($GitArgs -join ' ')"
    }
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "Git for Windows is required. Install it before continuing."
}

if (-not (Test-Path $PatchPath -PathType Leaf)) {
    throw "Shinobi Servo patch is missing: $PatchPath"
}

Write-Host "Synchronizing and initializing the pinned Servo submodule..." -ForegroundColor Cyan
Invoke-Git -GitArgs @("-C", $ProjectRoot, "submodule", "sync", "--recursive")
Invoke-Git -GitArgs @("-C", $ProjectRoot, "submodule", "update", "--init", "--recursive", "engine/servo")

if (-not (Test-Path (Join-Path $ServoPath "mach") -PathType Leaf)) {
    throw "Servo checkout is incomplete: $ServoPath"
}

$ActualServoCommit = (& git -C $ServoPath rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0) {
    throw "Could not read the Servo checkout revision."
}

if ($ActualServoCommit -ne $ExpectedServoCommit) {
    throw "Servo revision mismatch. Expected $ExpectedServoCommit but found $ActualServoCommit. Refusing to patch an unpinned engine."
}

Write-Host "Servo revision verified: $ActualServoCommit" -ForegroundColor Green

Write-Host "Checking the Shinobi patch..." -ForegroundColor Cyan
& git -C $ServoPath apply --check $PatchPath
$PatchCheckExit = $LASTEXITCODE

if ($PatchCheckExit -eq 0) {
    Invoke-Git -GitArgs @("-C", $ServoPath, "apply", $PatchPath)
    Write-Host "Applied Shinobi's Servo integration patch." -ForegroundColor Green
}
else {
    & git -C $ServoPath apply --reverse --check $PatchPath
    $ReverseCheckExit = $LASTEXITCODE

    if ($ReverseCheckExit -eq 0) {
        Write-Host "Shinobi's Servo patch is already applied; no changes made." -ForegroundColor Green
    }
    else {
        throw "The Shinobi patch neither applies cleanly nor appears fully applied. No reset or cleanup was attempted. Inspect the Servo checkout before proceeding."
    }
}

if ($Build) {
    Write-Host "Building Shinobi using Servo's Windows build system..." -ForegroundColor Cyan
    Push-Location $ServoPath
    try {
        & .\mach build --dev
        if ($LASTEXITCODE -ne 0) {
            throw "Servo/Servoshell build failed with exit code $LASTEXITCODE."
        }
    }
    finally {
        Pop-Location
    }

    Write-Host "Build completed. The debug executable is produced by Servo's build system." -ForegroundColor Green
}
else {
    Write-Host "Bootstrap complete. Run this script with -Build to compile Shinobi." -ForegroundColor Green
}
