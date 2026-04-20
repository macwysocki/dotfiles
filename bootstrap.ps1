# =============================================================================
# bootstrap.ps1 — Windows dev environment bootstrap
# Usage: irm https://raw.githubusercontent.com/you/dotfiles/main/bootstrap.ps1 | iex
# =============================================================================

param(
    [switch]$SkipWSL,
    [switch]$SkipDotfiles,
    [string]$DotfilesRepo = "https://github.com/macwysocki/dotfiles"
)

$ErrorActionPreference = "Stop"

function Write-Step  { param($msg) Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok    { param($msg) Write-Host "  v $msg" -ForegroundColor Green }
function Write-Skip  { param($msg) Write-Host "  ~ $msg" -ForegroundColor DarkGray }
function Write-Fail  { param($msg) Write-Host "  x $msg" -ForegroundColor Red }

function Install-WingetPackage {
    param($Id, $Label)
    $installed = winget list --id $Id 2>$null | Select-String $Id
    if ($installed) {
        Write-Skip "$Label already installed"
    } else {
        Write-Host "  installing $Label..." -NoNewline
        winget install --id $Id -e --silent --accept-package-agreements --accept-source-agreements 2>$null
        Write-Ok "$Label installed"
    }
}

function Test-Command { param($cmd) return !!(Get-Command $cmd -ErrorAction SilentlyContinue) }

# ── Banner ────────────────────────────────────────────────────────────────────
Clear-Host
Write-Host @"

  oooooooo  oooooooo ooooooooo oooooooooo ooooo ooooo     ooooooooo  ooooooooo
  oo    oo oo    oo    oo    oo oo        oo    oo    oo  oo        oo
  oo    oo oo    oo    oo    oo ooooooo   oo    oo    oo  ooooooo    ooooooo
  oo    oo oo    oo    oo    oo oo        oo    oo    oo  oo              oo
  oooooooo  oooooooo   oo    oo oo        ooooo ooooooo   ooooooooo ooooooo

  Windows Bootstrap -- bare metal to working dev environment
"@ -ForegroundColor Cyan

# ── Preflight ─────────────────────────────────────────────────────────────────
Write-Step "Preflight checks"

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Fail "Run this script as Administrator"
    exit 1
}

if (-not (Test-Command winget)) {
    Write-Fail "winget not found. Install App Installer from the Microsoft Store first."
    exit 1
}

Write-Ok "Running as Administrator"
Write-Ok "winget available"

# ── Core Dev Tools ────────────────────────────────────────────────────────────
Write-Step "Installing core dev tools"

Install-WingetPackage "Git.Git"                     "Git"
Install-WingetPackage "Microsoft.VisualStudioCode"  "VS Code"
Install-WingetPackage "Docker.DockerDesktop"        "Docker Desktop"
Install-WingetPackage "twpayne.chezmoi"             "chezmoi"
Install-WingetPackage "casey.just"                  "just (task runner)"
Install-WingetPackage "starship.starship"           "Starship prompt"
Install-WingetPackage "sharkdp.bat"                 "bat (better cat)"
Install-WingetPackage "junegunn.fzf"                "fzf (fuzzy finder)"
Install-WingetPackage "BurntSushi.ripgrep.MSVC"     "ripgrep"
Install-WingetPackage "Microsoft.WindowsTerminal"   "Windows Terminal"

# Refresh PATH so newly installed tools are available
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
            [System.Environment]::GetEnvironmentVariable("Path", "User")

# ── Language Runtimes ─────────────────────────────────────────────────────────
Write-Step "Installing language runtimes"

Install-WingetPackage "Microsoft.DotNet.SDK.9" ".NET 9 SDK"

if (Test-Command rustup) {
    Write-Skip "Rust already installed"
} else {
    winget install --id Rustlang.Rustup -e --silent --accept-package-agreements 2>$null
    $env:Path += ";$env:USERPROFILE\.cargo\bin"
    rustup default stable 2>$null
    Write-Ok "Rust installed"
}

if (-not (Test-Command fnm)) {
    Install-WingetPackage "Schniz.fnm" "fnm (Node version manager)"
    $env:Path += ";$env:USERPROFILE\AppData\Roaming\fnm"
} else {
    Write-Skip "fnm already installed"
}

fnm install --lts 2>$null
fnm default lts-latest 2>$null
Write-Ok "Node LTS active"

# ── WSL2 ──────────────────────────────────────────────────────────────────────
if (-not $SkipWSL) {
    Write-Step "WSL2 setup"
    $installWSL = Read-Host "  Install WSL2 with Ubuntu? (y/n)"
    if ($installWSL -eq "y") {
        wsl --install -d Ubuntu --no-launch
        Write-Ok "WSL2 Ubuntu queued (will complete on next reboot)"
        Write-Host "  After reboot, run bootstrap.sh inside WSL" -ForegroundColor Yellow
    } else {
        Write-Skip "WSL2 skipped"
    }
}

# ── Git identity (chezmoi template data) ─────────────────────────────────────
Write-Step "Git identity"

$ChezmoiData = Join-Path $env:USERPROFILE ".chezmoidata.toml"

if ((Test-Path $ChezmoiData) -and (Select-String -Path $ChezmoiData -Pattern "git_name" -Quiet)) {
    Write-Skip "Git identity already set in ~/.chezmoidata.toml"
} else {
    Write-Host "  This will be written to ~/.chezmoidata.toml (not committed to the repo)`n" -ForegroundColor DarkGray

    # Prompt for name — keep asking until non-empty
    do {
        $GitName = Read-Host "  Your name "
        if ([string]::IsNullOrWhiteSpace($GitName)) {
            Write-Host "  Name cannot be empty." -ForegroundColor Red
        }
    } while ([string]::IsNullOrWhiteSpace($GitName))

    # Prompt for email — keep asking until non-empty
    do {
        $GitEmail = Read-Host "  Your email"
        if ([string]::IsNullOrWhiteSpace($GitEmail)) {
            Write-Host "  Email cannot be empty." -ForegroundColor Red
        }
    } while ([string]::IsNullOrWhiteSpace($GitEmail))

    # Write chezmoi data file
    $tomlContent = @"
# chezmoi template data -- machine-specific, never committed to the repo
# Edit with: chezmoi edit-config
git_name  = "$GitName"
git_email = "$GitEmail"
"@
    Set-Content -Path $ChezmoiData -Value $tomlContent -Encoding UTF8
    Write-Ok "Git identity saved to ~/.chezmoidata.toml"
}

# ── Dotfiles ──────────────────────────────────────────────────────────────────
if (-not $SkipDotfiles) {
    Write-Step "Applying dotfiles via chezmoi"
    # chezmoi init clones the repo; apply renders templates using chezmoidata.toml
    chezmoi init --apply $DotfilesRepo
    Write-Ok "Dotfiles applied"
}

# ── PowerShell profile ────────────────────────────────────────────────────────
Write-Step "Configuring PowerShell profile"

$profileDir = Split-Path $PROFILE
if (-not (Test-Path $profileDir)) { New-Item -ItemType Directory -Path $profileDir -Force | Out-Null }

# Pull profile.ps1 from chezmoi source if available, otherwise write inline
$ChezmoiProfile = Join-Path (chezmoi source-path) "config\powershell\profile.ps1"
if (Test-Path $ChezmoiProfile) {
    Copy-Item -Path $ChezmoiProfile -Destination $PROFILE -Force
    Write-Ok "PowerShell profile copied from dotfiles"
} else {
    @'
Invoke-Expression (&starship init powershell)
fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression
Set-Alias -Name cat  -Value bat   -Option AllScope
Set-Alias -Name grep -Value rg    -Option AllScope
Set-Alias -Name j    -Value just  -Option AllScope
function g   { git @args }
function gs  { git status -sb }
function ga  { git add @args }
function gc  { git commit @args }
function gp  { git push @args }
function gl  { git pull @args }
function d   { docker @args }
function dc  { docker compose @args }
$env:DOTNET_CLI_TELEMETRY_OPTOUT = "1"
$env:DOTNET_NOLOGO = "1"
$env:Path += ";$env:USERPROFILE\.cargo\bin"
if (Get-Command just -ErrorAction SilentlyContinue) {
    just --completions powershell | Out-String | Invoke-Expression
}
function dev { Set-Location "$env:USERPROFILE\dev" }
function tasks { just --list }
function c. { code . }
'@ | Set-Content -Path $PROFILE -Force
    Write-Ok "PowerShell profile written (inline fallback)"
}

# ── Done ──────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "  Bootstrap complete!" -ForegroundColor Green
Write-Host ""
Write-Host "  Next steps:" -ForegroundColor DarkGray
Write-Host "    1. Restart your terminal (or reboot if WSL2 was installed)" -ForegroundColor DarkGray
Write-Host "    2. Sign into VS Code Settings Sync (GitHub account)" -ForegroundColor DarkGray
Write-Host "    3. Clone your repos and run: just dev" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  On WSL: open Ubuntu and run:" -ForegroundColor DarkGray
Write-Host "    curl -fsSL https://raw.githubusercontent.com/you/dotfiles/main/bootstrap.sh | bash" -ForegroundColor DarkGray
Write-Host ""
