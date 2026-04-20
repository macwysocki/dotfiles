# =============================================================================
# install-profile.ps1 — install a named package profile on Windows
# Usage: .\install-profile.ps1 current
#        .\install-profile.ps1 sprint-23
# =============================================================================

param([string]$Profile = "current")

$PackagesDir = Join-Path $PSScriptRoot "..\packages"
$ProfileFile = Join-Path $PackagesDir "$Profile.txt"

function Write-Ok   { param($m) Write-Host "  ✓ $m" -ForegroundColor Green }
function Write-Skip { param($m) Write-Host "  ~ $m" -ForegroundColor DarkGray }
function Write-Fail { param($m) Write-Host "  ✗ $m" -ForegroundColor Red }

if (-not (Test-Path $ProfileFile)) {
    Write-Fail "Profile not found: $ProfileFile"
    Write-Host "Available profiles:"
    Get-ChildItem "$PackagesDir\*.txt" | ForEach-Object { Write-Host "  $($_.BaseName)" }
    exit 1
}

Write-Host "`nInstalling profile: $Profile" -ForegroundColor Cyan

Get-Content $ProfileFile | ForEach-Object {
    # Strip inline comments and whitespace
    $pkg = ($_ -split '#')[0].Trim()
    if ([string]::IsNullOrWhiteSpace($pkg)) { return }

    $installed = winget list --id $pkg 2>$null | Select-String $pkg
    if ($installed) {
        Write-Skip "$pkg already installed"
    } else {
        winget install --id $pkg -e --silent --accept-package-agreements --accept-source-agreements 2>$null
        Write-Ok "$pkg installed"
    }
}

Write-Host "`nProfile '$Profile' installed.`n" -ForegroundColor Green
