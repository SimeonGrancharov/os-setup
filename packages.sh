#!/bin/bash

# Each entry: "type|name[|config_source:config_target|...]"
# Types: formula (brew), cask (brew --cask), config (no install, symlinks only)
PROGRAMS=(
  "formula|neovim|nvimconfig:$HOME/.config/nvim"
  "formula|tmux|.tmux.conf:$HOME/.tmux.conf"
  "formula|fzf"
  "formula|ripgrep"
  "formula|node"
  "formula|nvm"
  "formula|btop|btop.conf:$HOME/.config/btop/btop.conf"
  "formula|bat|bat-config:$HOME/.config/bat/config|bat-log.sublime-syntax:$HOME/.config/bat/syntaxes/log.sublime-syntax"
  "formula|git-delta"
  "formula|gh"
  "formula|zoxide"
  "formula|eza"
  "formula|rust"
  "formula|pipx"
  "formula|htop|htoprc:$HOME/.config/htop/htoprc"
  "formula|wget"
  "formula|mycli"
  "cask|ghostty|ghostty-config:$HOME/.config/ghostty/config"
  "cask|font-hack-nerd-font"
  "cask|font-fira-code-nerd-font"
  "cask|arc"
  "cask|ardia-browser/tap/ardia@nightly"
  "cask|codex"
  "cask|ngrok"
  "config|zsh|.zshrc:$HOME/.zshrc"
  "config|gh-dash|gh-dash-config.yml:$HOME/.config/gh-dash/config.yml"
  "config|git|git/pre-commit:$HOME/.config/git/hooks/pre-commit|git/gitignore_global:$HOME/.gitignore_global"
  "config|claude|claude/CLAUDE.md:$HOME/.claude/CLAUDE.md|claude/statusline.sh:$HOME/.claude/statusline.sh|claude/skills/fan-out:$HOME/.claude/skills/fan-out|claude/skills/update-chain:$HOME/.claude/skills/update-chain|claude/skills/emojify:$HOME/.claude/skills/emojify|claude/skills/emojify/emojify.py:$HOME/.local/bin/emojify"
)

parse_program() {
  IFS='|' read -ra _fields <<< "$1"
  PROG_TYPE="${_fields[0]}"
  PROG_NAME="${_fields[1]}"
  PROG_CONFIGS=("${_fields[@]:2}")
}

parse_config() {
  CONFIG_SOURCE="${1%%:*}"
  CONFIG_TARGET="${1#*:}"
}
