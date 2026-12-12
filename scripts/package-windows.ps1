<#
.SYNOPSIS
Build Shinobi and put the Windows package together in dist\Shinobi.

.DESCRIPTION
Servo's build system produces target\release\servoshell.exe. The Cargo binary
name stays "servoshell" on purpose, so Servo's own tools and tests keep working.
This script copies that file to dist\Shinobi\Shinobi.exe, copies the Shinobi
assets, copies the GStreamer runtime when a source is given, and prints the
Windows file properties of the new executable so the name can be checked.

The Windows properties (FileDescription, ProductName, OriginalFilename) come
from [package.metadata.winresource] in ports\servoshell\Cargo.toml, not from
this script.

.PARAMETER ServoRoot
The Servo checkout. Default: engine\servo in this repository.

.PARAMETER TargetDir
The Cargo target directory. Default: CARGO_TARGET_DIR, or <ServoRoot>\target.

.PARAMETER DistDir
The package folder. Default: dist\Shinobi in this repository.

.PARAMETER GStreamerRoot
The GStreamer MSVC install root (the folder that holds bin, lib and libexec).
When it is left out, the GStreamer files already in DistDir stay as they are.

.PARAMETER SkipBuild
Copy the present build without running mach.

.EXAMPLE
.\scripts\package-windows.ps1

.EXAMPLE
.\scripts\package-windows.ps1 -GStreamerRoot "C:\gstreamer\1.0\msvc_x86_64"

.EXAMPLE
.\scripts\package-windows.ps1 -SkipBuild
#>

[CmdletBinding()]
param(
    [string]$ServoRoot,
    [string]$TargetDir,
    [string]$DistDir,
    [string]$GStreamerRoot,
    [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $ServoRoot) { $ServoRoot = Join-Path $repoRoot 'engine\servo' }
if (-not $TargetDir) {
    if ($env:CARGO_TARGET_DIR) { $TargetDir = $env:CARGO_TARGET_DIR }
    else { $TargetDir = Join-Path $ServoRoot 'target' }
}
if (-not $DistDir) { $DistDir = Join-Path $repoRoot 'dist\Shinobi' }

$ServoRoot = [System.IO.Path]::GetFullPath($ServoRoot)
$TargetDir = [System.IO.Path]::GetFullPath($TargetDir)
$DistDir = [System.IO.Path]::GetFullPath($DistDir)

$mach = Join-Path $ServoRoot 'mach.ps1'
if (-not (Test-Path -LiteralPath $mach)) {
    throw "No mach.ps1 in '$ServoRoot'. Point -ServoRoot at the Servo checkout."
}

$running = Get-Process -Name Shinobi -ErrorAction SilentlyContinue
if ($running) {
    throw "Shinobi is running (PID $($running.Id -join ', ')). Close it, then run this script again."
}

Write-Host "Servo checkout : $ServoRoot"
Write-Host "Target dir     : $TargetDir"
Write-Host "Dist folder    : $DistDir"

# Servo's build puts the GStreamer runtime in the target directory. Use it when
# the caller did not name one, so a plain run copies the runtime too.
if (-not $GStreamerRoot) {
    $bundled = Join-Path $TargetDir 'dependencies\gstreamer\1.0\msvc_X86_64'
    if (Test-Path -LiteralPath (Join-Path $bundled 'bin\gstreamer-1.0-0.dll')) {
        $GStreamerRoot = $bundled
        Write-Host "GStreamer root : $GStreamerRoot (found in the build dependencies)"
    }
}

# Servo bootstraps GStreamer into <target>\dependencies. A build in another
# target directory cannot find it, so say this before the build fails.
$gstDependency = Join-Path $TargetDir 'dependencies\gstreamer\1.0\msvc_X86_64\bin\ffi-7.dll'
if (-not (Test-Path -LiteralPath $gstDependency) -and -not $env:GSTREAMER_1_0_ROOT_MSVC_X86_64) {
    Write-Warning "No GStreamer dependencies in '$TargetDir'. If the build stops with 'GStreamer libraries not found', pass the target directory that holds them with -TargetDir <path>."
}

if (-not $SkipBuild) {
    $previousTarget = $env:CARGO_TARGET_DIR
    $env:CARGO_TARGET_DIR = $TargetDir
    try {
        Push-Location $ServoRoot
        try {
            Write-Host 'Building: mach build --release'
            & $mach build --release
            if ($LASTEXITCODE -ne 0) {
                throw "mach build failed with exit code $LASTEXITCODE."
            }
        }
        finally {
            Pop-Location
        }
    }
    finally {
        if ($null -eq $previousTarget) { Remove-Item Env:\CARGO_TARGET_DIR -ErrorAction SilentlyContinue }
        else { $env:CARGO_TARGET_DIR = $previousTarget }
    }
}

$built = Join-Path $TargetDir 'release\servoshell.exe'
if (-not (Test-Path -LiteralPath $built)) {
    throw "No build at '$built'. Run without -SkipBuild."
}

New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
$exe = Join-Path $DistDir 'Shinobi.exe'

if (Test-Path -LiteralPath $exe) {
    # Keep the file that is replaced, so a bad build can be undone.
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backupDir = Join-Path $repoRoot "backups\dist-exe-$stamp"
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
    Copy-Item -LiteralPath $exe -Destination (Join-Path $backupDir 'Shinobi.exe') -Force
    Write-Host "Previous exe saved to $backupDir"
}

Copy-Item -LiteralPath $built -Destination $exe -Force
Write-Host "Copied $built"

# The build puts the runtime DLLs next to the exe: ANGLE (libEGL, libGLESv2) for
# GL, and the MSVC runtime. The package needs them, or the window stops at
# "egl function was not loaded".
$releaseDir = Split-Path -Parent $built
$releaseDlls = Join-Path $releaseDir '*.dll'
if (-not (Test-Path -Path $releaseDlls)) {
    throw "No runtime DLLs next to the build in '$releaseDir'. The package would not start."
}
Copy-Item -Path $releaseDlls -Destination $DistDir -Force
Write-Host "Copied the runtime DLLs from $releaseDir"
if ((Test-Path -LiteralPath (Join-Path $releaseDir 'libEGL.dll')) -and
    -not (Test-Path -LiteralPath (Join-Path $DistDir 'libEGL.dll'))) {
    throw "libEGL.dll is in '$releaseDir' but not in '$DistDir'."
}

$assetSource = Join-Path $repoRoot 'assets'
$assetTarget = Join-Path $DistDir 'assets'
New-Item -ItemType Directory -Force -Path $assetTarget | Out-Null
foreach ($name in @('shinobi.png', 'shinobi.ico')) {
    $source = Join-Path $assetSource $name
    if (Test-Path -LiteralPath $source) {
        Copy-Item -LiteralPath $source -Destination (Join-Path $assetTarget $name) -Force
    }
    else {
        Write-Warning "Asset not found: $source"
    }
}
Write-Host "Copied assets to $assetTarget"

# Servo's non-production build looks for a "resources" folder beside the exe
# and serves resource:// pages from it. Without it the app logs
# "Can't find resources directory" and resource pages stay blank.
$resourceSource = Join-Path $ServoRoot 'resources'
if (-not (Test-Path -LiteralPath $resourceSource)) {
    throw "No resources folder in '$ServoRoot'. The package would log 'Can't find resources directory'."
}
$resourceTarget = Join-Path $DistDir 'resources'
New-Item -ItemType Directory -Force -Path $resourceTarget | Out-Null
Copy-Item -Path (Join-Path $resourceSource '*') -Destination $resourceTarget -Recurse -Force
Write-Host "Copied the Servo resources from $resourceSource"

if ($GStreamerRoot) {
    $GStreamerRoot = [System.IO.Path]::GetFullPath($GStreamerRoot)
    if (-not (Test-Path -LiteralPath $GStreamerRoot)) {
        throw "GStreamer root not found: '$GStreamerRoot'."
    }

    # The launcher puts the package folder on PATH, so the core DLLs go next to
    # the exe. They also stay in bin\ because the plugin scanner looks there.
    $binDlls = Join-Path $GStreamerRoot 'bin\*.dll'
    Copy-Item -Path $binDlls -Destination $DistDir -Force
    $binTarget = Join-Path $DistDir 'bin'
    New-Item -ItemType Directory -Force -Path $binTarget | Out-Null
    Copy-Item -Path $binDlls -Destination $binTarget -Force

    $pluginSource = Join-Path $GStreamerRoot 'lib\gstreamer-1.0'
    if (Test-Path -LiteralPath $pluginSource) {
        $pluginTarget = Join-Path $DistDir 'lib\gstreamer-1.0'
        New-Item -ItemType Directory -Force -Path $pluginTarget | Out-Null
        Copy-Item -Path (Join-Path $pluginSource '*.dll') -Destination $pluginTarget -Force
    }

    $scannerSource = Join-Path $GStreamerRoot 'libexec\gstreamer-1.0\gst-plugin-scanner.exe'
    if (Test-Path -LiteralPath $scannerSource) {
        $scannerTarget = Join-Path $DistDir 'libexec\gstreamer-1.0'
        New-Item -ItemType Directory -Force -Path $scannerTarget | Out-Null
        Copy-Item -LiteralPath $scannerSource -Destination $scannerTarget -Force
    }

    $shareSource = Join-Path $GStreamerRoot 'share\gstreamer-1.0'
    if (Test-Path -LiteralPath $shareSource) {
        $shareTarget = Join-Path $DistDir 'share\gstreamer-1.0'
        New-Item -ItemType Directory -Force -Path $shareTarget | Out-Null
        # Copy the contents, not the folder: copying the folder into an existing
        # folder makes a second run nest it one level deeper each time.
        Copy-Item -Path (Join-Path $shareSource '*') -Destination $shareTarget -Recurse -Force
    }

    # Plugins changed, so the old registry is stale.
    $registry = Join-Path $DistDir 'gst-registry.bin'
    if (Test-Path -LiteralPath $registry) {
        Remove-Item -LiteralPath $registry -Force
        Write-Host 'Removed the old gst-registry.bin; it is made again at the next start.'
    }

    Write-Host "Copied the GStreamer runtime from $GStreamerRoot"
}
else {
    $coreDll = Join-Path $DistDir 'gstreamer-1.0-0.dll'
    if (-not (Test-Path -LiteralPath $coreDll)) {
        throw "No GStreamer runtime in '$DistDir'. Run again with -GStreamerRoot <install root>."
    }
    Write-Warning 'No -GStreamerRoot given; the GStreamer files already in the package folder were kept.'
}

$info = (Get-Item -LiteralPath $exe).VersionInfo
Write-Host ''
Write-Host 'Windows file properties of the new build:'
Write-Host "  File         : $exe"
Write-Host ('  Size         : {0:N0} bytes' -f (Get-Item -LiteralPath $exe).Length)
Write-Host "  Description  : $($info.FileDescription)"
Write-Host "  Product      : $($info.ProductName)"
Write-Host "  Original name: $($info.OriginalFilename)"
Write-Host "  Company      : $($info.CompanyName)"
Write-Host "  Internal name: $($info.InternalName)"
Write-Host "  Version      : $($info.FileVersion)"
Write-Host "  Copyright    : $($info.LegalCopyright)"
Write-Host ''
Write-Host "Start it with: $DistDir\Launch Shinobi.cmd"
