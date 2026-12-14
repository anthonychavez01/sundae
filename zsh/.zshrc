# ---- history ----
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS

# ---- tab completion ----
autoload -Uz compinit && compinit

# ---- tools ----
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"
source <(fzf --zsh)

# ---- shortcuts ----
alias ls='eza --group-directories-first'
alias ll='eza -l --git --group-directories-first'
alias la='eza -la --git --group-directories-first'
alias tree='eza --tree'
alias cat='bat --paging=never'
alias top='btop'

fastfetch

# edit Windows Terminal settings in Neovim, then back them up to dotfiles
wtconf() {
  local wt="/mnt/c/Users/ithelpdesk1/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json"
  nvim "$wt" && cp "$wt" ~/dotfiles/windows-terminal/settings.json && echo "backed up to dotfiles"
}
