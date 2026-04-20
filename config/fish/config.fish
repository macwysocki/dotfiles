# =============================================================================
# config.fish — Fish shell config for Linux / WSL
# Place at: ~/.config/fish/config.fish  (chezmoi manages this)
# =============================================================================

# ── Path ──────────────────────────────────────────────────────────────────────
# Order matters: earlier entries take priority

fish_add_path $HOME/.dotnet                  # .NET SDK
fish_add_path $HOME/.dotnet/tools            # dotnet global tools (dotnet-ef, etc.)
fish_add_path $HOME/.cargo/bin               # Rust / Cargo binaries
fish_add_path $HOME/.local/bin               # chezmoi, user-installed tools
fish_add_path $HOME/.local/share/fnm         # fnm binary itself

# ── Core tool init ────────────────────────────────────────────────────────────

# Starship prompt
if command -q starship
    starship init fish | source
end

# fnm — Node version manager (activates the current Node version + sets up auto-switching)
if command -q fnm
    fnm env --use-on-cd --shell fish | source
end

# ── Environment variables ─────────────────────────────────────────────────────

set -gx DOTNET_CLI_TELEMETRY_OPTOUT 1        # opt out of .NET telemetry
set -gx DOTNET_NOLOGO 1                      # suppress .NET startup logo
set -gx ASPNETCORE_ENVIRONMENT Development   # default ASP.NET env

set -gx CARGO_HOME $HOME/.cargo
set -gx RUSTUP_HOME $HOME/.rustup

# Editor — prefer VS Code if available, fall back to nano
if command -q code
    set -gx EDITOR "code --wait"
    set -gx GIT_EDITOR "code --wait"
else
    set -gx EDITOR nano
end

# ── Abbreviations (like aliases but smarter in Fish) ──────────────────────────
# git
abbr --add g    git
abbr --add gs   git status -sb
abbr --add ga   git add
abbr --add gaa  git add -A
abbr --add gc   git commit
abbr --add gcm  git commit -m
abbr --add gp   git push
abbr --add gl   git pull
abbr --add gco  git checkout
abbr --add gsw  git switch
abbr --add gb   git branch
abbr --add gd   git diff
abbr --add glg  git log --oneline --graph --decorate --all
abbr --add gwip 'git add -A && git commit -m wip'

# docker
abbr --add d    docker
abbr --add dc   docker compose
abbr --add dcu  docker compose up -d
abbr --add dcd  docker compose down
abbr --add dcl  docker compose logs -f

# just — task runner
abbr --add j    just
abbr --add jl   just --list

# .NET
abbr --add dn   dotnet
abbr --add dnr  dotnet run
abbr --add dnw  dotnet watch run
abbr --add dnb  dotnet build
abbr --add dnt  dotnet test
abbr --add dnrs dotnet restore

# navigation
abbr --add ..   cd ..
abbr --add ...  cd ../..
abbr --add c.   code .

# modern CLI replacements
if command -q bat
    abbr --add cat bat
end
if command -q rg
    abbr --add grep rg
end

# ── Functions ─────────────────────────────────────────────────────────────────

# Go to dev directory
function dev
    cd ~/dev
end

# Show all just recipes in current project
function tasks
    just --list
end

# mkdir + cd in one step
function mkcd
    mkdir -p $argv[1] && cd $argv[1]
end

# Quick dotfiles update
function dotfiles-update
    chezmoi update && echo "Dotfiles updated."
end

# Install current sprint packages
function install-current
    bash (chezmoi source-path)/install/install-profile.sh current
end

# Show all tool versions at a glance
function versions
    echo "dotnet : "(dotnet --version 2>/dev/null || echo 'not found')
    echo "node   : "(node --version 2>/dev/null || echo 'not found')
    echo "npm    : "(npm --version 2>/dev/null || echo 'not found')
    echo "rust   : "(rustc --version 2>/dev/null || echo 'not found')
    echo "cargo  : "(cargo --version 2>/dev/null || echo 'not found')
    echo "docker : "(docker --version 2>/dev/null || echo 'not found')
    echo "just   : "(just --version 2>/dev/null || echo 'not found')
    echo "git    : "(git --version 2>/dev/null || echo 'not found')
end

# ── WSL-specific ──────────────────────────────────────────────────────────────
# Detect WSL and set up Windows interop conveniences

if test -f /proc/sys/fs/binfmt_misc/WSLInterop
    # Open Windows Explorer in current directory
    function explore
        explorer.exe .
    end

    # Open a path in VS Code on the Windows side (faster than WSL VS Code for some cases)
    function wcode
        cmd.exe /c "code $argv" 2>/dev/null
    end

    # Convenience: get Windows username
    set -gx WIN_USER (cmd.exe /c "echo %USERNAME%" 2>/dev/null | string trim)

    # Quick jump to Windows user home from WSL
    function winhome
        cd /mnt/c/Users/$WIN_USER
    end
end

# ── Local overrides ───────────────────────────────────────────────────────────
# Machine-specific config that isn't committed to the dotfiles repo.
# Create this file for secrets, local PATH additions, etc.

if test -f $HOME/.config/fish/local.fish
    source $HOME/.config/fish/local.fish
end
