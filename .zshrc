export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="spaceship"

plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

source $ZSH/oh-my-zsh.sh

# Homebrew first on PATH, ahead of /usr/bin (system python, ruby, git ...)
eval "$(/opt/homebrew/bin/brew shellenv)"

# nvm after brew shellenv so nvm's node shadows /opt/homebrew/bin/node
export NVM_DIR="$HOME/.nvm"
[ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh"
[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"

# Vi mode
bindkey -v
# Aliases
alias l="eza -la --icons --git"
alias ls="eza"
alias tree="eza --tree"
alias v="nvim"

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# Machine-specific overrides
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# fzf shell integration: Ctrl-R fuzzy history, Ctrl-T file picker, Alt-C cd
# (must come after vi mode so its bindings win)
source <(fzf --zsh)

# Zoxide (keep last — it wants to be initialized at the end of the file)
eval "$(zoxide init zsh --cmd cd)"

# --- Cubby dev environment ---
export PATH="/opt/homebrew/opt/mysql@8.4/bin:$PATH"
# --- end Cubby dev environment ---
