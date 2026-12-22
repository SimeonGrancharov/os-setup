# os-setup

macOS development environment setup with automated installation and symlinked dotfiles.

## What's included

### Terminal & Shell

- **Ghostty** terminal with Rose Pine Moon theme, transparency, and auto-launch into tmux
- **Zsh** with Oh My Zsh, Spaceship prompt, Vi mode, autosuggestions, and syntax highlighting
- **Tmux** with `Ctrl-A` prefix, vim-style navigation, seamless Neovim pane switching, and Rose Pine status bar
- **TPM** (tmux plugin manager) with `tmux-sensible` and `tmux-agent-sidebar` plugins
- **Machine-specific overrides** via `~/.zshrc.local` (see `.zshrc.local.example`)

### Editor

- **Neovim** config (git submodule) with LSP, Treesitter, fzf, gitsigns, Claude Code integration, and more

### CLI Tools

| Tool | Purpose |
|------|---------|
| fzf | Fuzzy finder |
| ripgrep | Fast search |
| eza | Modern `ls` with icons and git status |
| zoxide | Smart `cd` |
| bat | `cat` with syntax highlighting |
| git-delta | Better git diffs (Rose Pine theme) |
| btop | System monitor (vim keys) |
| gh | GitHub CLI |
| gh-dash | GitHub dashboard with custom keybindings |
| gh-enhance | GitHub CLI enhancement |
| node | Node.js runtime |
| nvm | Node version manager |
| rust | Rust toolchain |
| tree-sitter-cli | Tree-sitter parser (for Neovim) |
| claude | Claude Code AI assistant |
| pipx | Isolated Python CLI installs |
| keystroke-count | Keystroke tracking (via pipx) |
| htop | Process viewer (config included) |
| wget | Downloads |
| mycli | MySQL client with autocompletion |

### Apps (Homebrew Casks)

Ghostty, Arc, Ardia (nightly), Codex, ngrok, Hack Nerd Font, Fira Code Nerd Font

Language runtimes, databases and cloud SDKs are not installed here: each project's own
setup script owns its Java, Python, pnpm, MySQL and gcloud versions.

### Git

- Global `pre-commit` hook that strips `console.log('[MONKA]', …)` debug lines from staged JS/TS
- Global ignore file (`.claude/`), `pull.rebase`, `co` alias, delta as pager

### Claude Code

- Global `CLAUDE.md` instructions and status line script (symlinked)
- Custom skills: `fan-out`, `update-chain`, `emojify` (also on `PATH` as `emojify`)
- `settings.json` seeded once on first run, then owned by Claude Code
- `tmux-agent-sidebar` plugin registered from the tmux plugin checkout

Work-specific skills, repo-local `.claude/settings.local.json` files, shell functions with
internal details and the `~/.claude/projects` memory are deliberately not in this public repo.
Carry them over by hand.

## Prerequisites

- macOS
- Xcode Command Line Tools (`xcode-select --install`)

## Usage

### Install everything

```sh
git clone --recurse-submodules git@github.com:SimeonGrancharov/os-setup.git
cd os-setup
./setup.sh
```

### Remove everything

```sh
./cleanup.sh
```

## Shell Aliases

| Alias | Command |
|-------|---------|
| `l` | `eza -la --icons --git` |
| `ls` | `eza` |
| `tree` | `eza --tree` |
| `v` | `nvim` |
| `cd` | `zoxide` (smart directory jumping) |

## Key Tmux Bindings

| Key | Action |
|-----|--------|
| `Ctrl-A` | Prefix |
| `\|` | Split vertical |
| `-` | Split horizontal |
| `Ctrl-h/j/k/l` | Navigate panes (works across Neovim, no prefix) |
| `prefix + H/J/K/L` | Resize panes |
| `prefix + b t` | Btop popup |
| `prefix + I` | Install tmux plugins (TPM) |
| `prefix + U` | Update tmux plugins (TPM) |

## Theme

Rose Pine Moon across all tools — Ghostty, tmux, Neovim, delta, and btop (Gruvbox).
