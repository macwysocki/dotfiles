#!/usr/bin/env bash
# =============================================================================
# bootstrap.sh — Linux / WSL dev environment bootstrap
# Usage: curl -fsSL https://raw.githubusercontent.com/you/dotfiles/main/bootstrap.sh | bash
# =============================================================================

set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/macwysocki/dotfiles}"

# ── Colours ───────────────────────────────────────────────────────────────────
CYAN='\033[0;36m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
RED='\033[0;31m'; GRAY='\033[0;90m'; RESET='\033[0m'

step()  { echo -e "\n${CYAN}==> $*${RESET}"; }
ok()    { echo -e "  ${GREEN}✓ $*${RESET}"; }
skip()  { echo -e "  ${GRAY}~ $*${RESET}"; }
warn()  { echo -e "  ${YELLOW}⚠ $*${RESET}"; }
fail()  { echo -e "  ${RED}✗ $*${RESET}"; exit 1; }

has() { command -v "$1" &>/dev/null; }

# ── Detect environment ────────────────────────────────────────────────────────
is_wsl()   { [[ -f /proc/sys/fs/binfmt_misc/WSLInterop ]] || grep -qi microsoft /proc/version 2>/dev/null; }
is_linux() { [[ "$(uname -s)" == "Linux" ]]; }

# ── Banner ────────────────────────────────────────────────────────────────────
echo -e "${CYAN}"
cat <<'EOF'

  ██████╗  ██████╗ ████████╗███████╗██╗██╗     ███████╗███████╗
  ██╔══██╗██╔═══██╗╚══██╔══╝██╔════╝██║██║     ██╔════╝██╔════╝
  ██║  ██║██║   ██║   ██║   █████╗  ██║██║     █████╗  ███████╗
  ██║  ██║██║   ██║   ██║   ██╔══╝  ██║██║     ██╔══╝  ╚════██║
  ██████╔╝╚██████╔╝   ██║   ██║     ██║███████╗███████╗███████║
  ╚═════╝  ╚═════╝    ╚═╝   ╚═╝     ╚═╝╚══════╝╚══════╝╚══════╝

  Linux / WSL Bootstrap — bare metal to working dev environment
EOF
echo -e "${RESET}"

if is_wsl; then
    echo -e "  ${YELLOW}WSL2 environment detected${RESET}"
else
    echo -e "  ${GREEN}Native Linux environment detected${RESET}"
fi

# ── System packages ───────────────────────────────────────────────────────────
step "Updating system and installing base packages"

if is_linux; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq \
        curl wget git build-essential pkg-config \
        libssl-dev libffi-dev zlib1g-dev \
        unzip zip tar \
        ca-certificates gnupg \
        fish                          `# shell` \
        bat fd-find ripgrep fzf       `# modern CLI tools` \
        jq                            `# JSON processor`

    # bat is installed as batcat on Ubuntu/Debian — symlink it
    if has batcat && ! has bat; then
        mkdir -p ~/.local/bin
        ln -sf "$(which batcat)" ~/.local/bin/bat
    fi

    ok "System packages installed"
fi

# ── .NET SDK ──────────────────────────────────────────────────────────────────
step "Installing .NET SDK"

if has dotnet; then
    skip ".NET already installed ($(dotnet --version))"
else
    curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
    chmod +x /tmp/dotnet-install.sh
    /tmp/dotnet-install.sh --channel 9.0 --install-dir "$HOME/.dotnet"
    rm /tmp/dotnet-install.sh
    export PATH="$HOME/.dotnet:$PATH"
    ok ".NET $(dotnet --version) installed"
fi

# ── Rust ──────────────────────────────────────────────────────────────────────
step "Installing Rust via rustup"

if has rustup; then
    skip "Rust already installed ($(rustc --version))"
else
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
    source "$HOME/.cargo/env"
    ok "Rust $(rustc --version) installed"
fi

step "Installing Cargo tools"
export PATH="$HOME/.cargo/bin:$PATH"

install_cargo_tool() {
    local bin="$1" pkg="${2:-$1}"
    if has "$bin"; then
        skip "$bin already installed"
    else
        echo -e "  installing $pkg..."
        cargo install "$pkg" --quiet
        ok "$bin installed"
    fi
}

install_cargo_tool just
install_cargo_tool starship

# ── Node via fnm ──────────────────────────────────────────────────────────────
step "Installing Node via fnm"

if has fnm; then
    skip "fnm already installed"
else
    curl -fsSL https://fnm.vercel.app/install | bash --no-modify-path \
        --install-dir "$HOME/.local/share/fnm"
    ok "fnm installed"
fi

export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --use-on-cd 2>/dev/null || true)"
fnm install --lts 2>/dev/null || true
fnm default lts-latest 2>/dev/null || true
ok "Node $(node --version 2>/dev/null || echo 'pending shell restart') active"

# ── Docker ────────────────────────────────────────────────────────────────────
step "Docker setup"

if is_wsl; then
    warn "WSL2 detected — skipping Docker Engine install"
    warn "Use Docker Desktop on the Windows host and enable WSL2 integration"
    warn "Settings → Resources → WSL Integration → enable your distro"
else
    if has docker; then
        skip "Docker already installed ($(docker --version))"
    else
        curl -fsSL https://get.docker.com | sh
        sudo usermod -aG docker "$USER"
        ok "Docker installed — log out and back in for group membership to apply"
    fi
fi

# ── Git identity (chezmoi template data) ─────────────────────────────────────
step "Git identity"

CHEZMOI_DATA="$HOME/.chezmoidata.toml"

if [[ -f "$CHEZMOI_DATA" ]] && grep -q "git_name" "$CHEZMOI_DATA" 2>/dev/null; then
    skip "Git identity already set in $CHEZMOI_DATA"
else
    echo -e "  This will be written to ${GRAY}~/.chezmoidata.toml${RESET} (not committed to the repo)\n"

    # Read name — keep prompting until non-empty
    while true; do
        read -rp "  Your name  : " GIT_NAME
        [[ -n "$GIT_NAME" ]] && break
        echo -e "  ${RED}Name cannot be empty.${RESET}"
    done

    # Read email — keep prompting until non-empty
    while true; do
        read -rp "  Your email : " GIT_EMAIL
        [[ -n "$GIT_EMAIL" ]] && break
        echo -e "  ${RED}Email cannot be empty.${RESET}"
    done

    # Write chezmoi data file
    cat > "$CHEZMOI_DATA" <<TOML
# chezmoi template data — machine-specific, never committed to the repo
# Edit with: chezmoi edit-config
git_name  = "$GIT_NAME"
git_email = "$GIT_EMAIL"
TOML

    ok "Git identity saved to ~/.chezmoidata.toml"
fi

# ── chezmoi + dotfiles ────────────────────────────────────────────────────────
step "Applying dotfiles via chezmoi"

if ! has chezmoi; then
    sh -c "$(curl -fsSL https://git.io/chezmoi)" -- -b "$HOME/.local/bin"
    export PATH="$HOME/.local/bin:$PATH"
fi

# chezmoi init clones the repo; apply renders templates using chezmoidata.toml
chezmoi init --apply "$DOTFILES_REPO"
ok "Dotfiles applied"

# ── Fish shell config ─────────────────────────────────────────────────────────
step "Configuring Fish shell"

FISH_CONFIG_DIR="$HOME/.config/fish"
mkdir -p "$FISH_CONFIG_DIR"

CHEZMOI_FISH="$(chezmoi source-path)/config/fish/config.fish"
if [[ -f "$CHEZMOI_FISH" && ! -f "$FISH_CONFIG_DIR/config.fish" ]]; then
    cp "$CHEZMOI_FISH" "$FISH_CONFIG_DIR/config.fish"
    ok "config.fish copied from dotfiles"
elif [[ -f "$FISH_CONFIG_DIR/config.fish" ]]; then
    ok "config.fish already in place (managed by chezmoi)"
else
    warn "config.fish not found — run 'chezmoi apply' manually after setup"
fi

LOCAL_TEMPLATE="$(chezmoi source-path)/config/fish/local.fish.template"
if [[ -f "$LOCAL_TEMPLATE" && ! -f "$FISH_CONFIG_DIR/local.fish.template" ]]; then
    cp "$LOCAL_TEMPLATE" "$FISH_CONFIG_DIR/local.fish.template"
    ok "local.fish.template copied"
fi

# ── Set Fish as default shell ─────────────────────────────────────────────────
if [[ "$SHELL" != *fish* ]]; then
    FISH_PATH="$(which fish)"
    if ! grep -q "$FISH_PATH" /etc/shells; then
        echo "$FISH_PATH" | sudo tee -a /etc/shells > /dev/null
    fi
    chsh -s "$FISH_PATH" && ok "Fish set as default shell" \
        || warn "Could not set Fish as default — run: chsh -s $(which fish)"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo -e "\n${GREEN}  ✅ Bootstrap complete!${RESET}"
cat <<EOF

  Next steps:
    1. Restart your shell (or open a new terminal)
    2. Sign into VS Code Settings Sync (GitHub account)
    3. Clone your repos and run: just dev

  Optional — machine-specific config (secrets, local paths):
    cp ~/.config/fish/local.fish.template ~/.config/fish/local.fish

  If you changed your default shell, log out and back in first.

EOF
