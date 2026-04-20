# =============================================================================
# profile.ps1 — PowerShell profile for Windows (bare, not WSL)
# Place at: $PROFILE  (usually ~/Documents/PowerShell/Microsoft.PowerShell_profile.ps1)
# =============================================================================

# ── Starship prompt ───────────────────────────────────────────────────────────
Invoke-Expression (&starship init powershell)

# ── fnm (Node version manager) ────────────────────────────────────────────────
fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression

# ── Aliases / abbreviations ───────────────────────────────────────────────────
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

# ── .NET ──────────────────────────────────────────────────────────────────────
$env:DOTNET_CLI_TELEMETRY_OPTOUT = "1"
$env:DOTNET_NOLOGO = "1"

# ── Rust / Cargo ──────────────────────────────────────────────────────────────
$env:Path += ";$env:USERPROFILE\.cargo\bin"

# ── just completions ─────────────────────────────────────────────────────────
if (Get-Command just -ErrorAction SilentlyContinue) {
    just --completions powershell | Out-String | Invoke-Expression
}

# ── Utilities ─────────────────────────────────────────────────────────────────

# Quick navigation
function dev { Set-Location "$env:USERPROFILE\dev" }

# Show all just recipes in current project
function tasks { just --list }

# Open current directory in VS Code
function c. { code . }
