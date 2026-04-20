#!/usr/bin/env bash
# =============================================================================
# install-profile.sh — install a named package profile
# Usage: ./install-profile.sh <profile-name>
#        ./install-profile.sh current
#        ./install-profile.sh sprint-23
# =============================================================================

set -euo pipefail

PROFILE_NAME="${1:-current}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES_DIR="$SCRIPT_DIR/../packages"
PROFILE_FILE="$PACKAGES_DIR/$PROFILE_NAME.txt"

GREEN='\033[0;32m'; GRAY='\033[0;90m'; RED='\033[0;31m'; RESET='\033[0m'
ok()   { echo -e "  ${GREEN}✓ $*${RESET}"; }
skip() { echo -e "  ${GRAY}~ $*${RESET}"; }
fail() { echo -e "  ${RED}✗ $*${RESET}"; }

is_wsl()   { [[ -f /proc/sys/fs/binfmt_misc/WSLInterop ]] || grep -qi microsoft /proc/version 2>/dev/null; }
is_linux() { [[ "$(uname -s)" == "Linux" ]]; }

if [[ ! -f "$PROFILE_FILE" ]]; then
    fail "Profile not found: $PROFILE_FILE"
    echo "  Available profiles:"
    ls "$PACKAGES_DIR"/*.txt 2>/dev/null | xargs -I{} basename {} .txt | sed 's/^/    /'
    exit 1
fi

echo -e "\nInstalling profile: ${GREEN}$PROFILE_NAME${RESET}"

install_linux() {
    local pkg="$1"
    # Cargo tools
    case "$pkg" in
        just|starship|ripgrep|bat|fd)
            cargo install "$pkg" --quiet && ok "$pkg (cargo)" || fail "$pkg"
            return ;;
    esac
    # apt
    sudo apt-get install -y -qq "$pkg" && ok "$pkg (apt)" || fail "$pkg"
}

while IFS= read -r line; do
    # Strip inline comments and whitespace
    pkg="${line%%#*}"
    pkg="${pkg// /}"
    [[ -z "$pkg" ]] && continue

    if is_linux || is_wsl; then
        install_linux "$pkg"
    fi

done < "$PROFILE_FILE"

echo -e "\n${GREEN}Profile '$PROFILE_NAME' installed.${RESET}\n"
