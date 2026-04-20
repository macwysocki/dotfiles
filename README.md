# dotfiles

Cross-platform dev environment — Windows (bare), Windows (WSL2), and Linux native.

## Fresh machine setup

### Windows (bare)

```powershell
# Run as Administrator in PowerShell
irm https://raw.githubusercontent.com/you/dotfiles/main/bootstrap.ps1 | iex
```

### Linux or WSL2

```bash
curl -fsSL https://raw.githubusercontent.com/you/dotfiles/main/bootstrap.sh | bash
```

That's it. ~5–10 minutes unattended. Restart your terminal when done.

---

## What gets installed

| Tool | Purpose |
|---|---|
| VS Code | Editor (settings sync via GitHub account) |
| Git | Version control |
| Docker Desktop / Engine | Containers |
| .NET 9 SDK | Backend / desktop |
| Rust + rustup | Systems / tooling |
| Node (via fnm) | Frontend |
| just | Task runner |
| starship | Shell prompt (works on all OSes) |
| bat, ripgrep, fd, fzf | Modern CLI replacements |
| chezmoi | Dotfiles manager |
| Fish shell (Linux/WSL) | Default shell on Linux/WSL |

---

## Day-to-day usage

### Install current sprint tools

```bash
# Linux / WSL
bash install/install-profile.sh current

# Windows (bare PowerShell)
.\install\install-profile.ps1 current
```

### Add sprint tools

Edit `packages/current.txt`, commit, push. Every machine picks it up next time.

### Project tasks

Every project has a `justfile`. Run `just` to see available recipes:

```
just            # list all recipes
just dev        # start API + frontend
just test       # run all tests
just versions   # show installed tool versions
```

---

## Repo structure

```
dotfiles/
├── bootstrap.ps1               # Windows entry point — run as Administrator
├── bootstrap.sh                # Linux / WSL entry point
│
├── install/
│   ├── install-profile.sh      # Linux/WSL: install a named package profile
│   └── install-profile.ps1     # Windows: install a named package profile
│
├── config/
│   ├── .gitconfig              # git config → ~/.gitconfig
│   ├── .editorconfig           # cross-platform formatting → project roots
│   ├── starship.toml           # shell prompt → ~/.config/starship.toml
│   ├── powershell/
│   │   └── profile.ps1         # PowerShell profile → $PROFILE (Windows bare)
│   ├── fish/
│   │   ├── config.fish         # Fish config → ~/.config/fish/config.fish (Linux/WSL)
│   │   └── local.fish.template # Machine-specific overrides template (not committed per machine)
│   ├── justfile.template       # Copy to project roots as `justfile`
│   └── devcontainer.template.json  # Copy to .devcontainer/devcontainer.json per project
│
└── packages/
    ├── core.txt                # always installed (reference)
    └── current.txt             # active sprint tools — edit as needed
```

### Where chezmoi puts each config file

| File in repo | Destination on machine |
|---|---|
| `config/.gitconfig` | `~/.gitconfig` |
| `config/starship.toml` | `~/.config/starship.toml` |
| `config/powershell/profile.ps1` | `~/Documents/PowerShell/Microsoft.PowerShell_profile.ps1` |
| `config/fish/config.fish` | `~/.config/fish/config.fish` |

---

## Fish shell (Linux / WSL)

Fish is the default shell on Linux and WSL. Key features of the config:

**Abbreviations** — expand as you type, not after:

| Type | Expands to |
|---|---|
| `gs` | `git status -sb` |
| `gwip` | `git add -A && git commit -m wip` |
| `dc` | `docker compose` |
| `dcu` | `docker compose up -d` |
| `j` | `just` |
| `dnw` | `dotnet watch run` |

**Functions:**

| Function | What it does |
|---|---|
| `versions` | Print all installed tool versions |
| `mkcd <dir>` | mkdir + cd in one step |
| `tasks` | Alias for `just --list` |
| `dotfiles-update` | Run `chezmoi update` |
| `install-current` | Install `packages/current.txt` |
| `explore` | Open Windows Explorer here (WSL only) |
| `winhome` | Jump to Windows user home (WSL only) |

**Machine-specific config** — copy `config/fish/local.fish.template` to
`~/.config/fish/local.fish` on each machine and fill in secrets, local paths, etc.
This file is never committed.

---

## WPF / Windows-only projects

WPF and WinUI 3 can only be built on Windows. On Linux/WSL:

- All cross-platform projects in a solution build and run normally
- `just build-wpf` detects the platform and prints a warning instead of failing
- Build WPF on your Windows machine or via a GitHub Actions `windows-latest` runner

---

## Per-project setup

1. Copy `config/justfile.template` → `justfile` in your project root, adjust names
2. Copy `config/devcontainer.template.json` → `.devcontainer/devcontainer.json`, adjust SDK/ports
3. Copy `config/.editorconfig` → project root and commit it (applies to all contributors)

---

## Secrets

Never commit secrets. Options:

- **`local.fish`** — shell-level env vars (tokens, keys) on Linux/WSL, never committed
- **chezmoi encrypted secrets** — `chezmoi encrypt secret.txt` (uses `age` encryption)
- **`.env` files** — per-project, git-ignored; document required variables in `.env.example`
