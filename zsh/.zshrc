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


# edit Windows Terminal settings in Neovim, then back them up to dotfiles
wtconf() {
  local wt="$(winhome)/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json"
  nvim "$wt" && cp "$wt" ~/dotfiles/windows-terminal/settings.json && echo "backed up to dotfiles"
}

# ---- completion menu ----
zstyle ':completion:*' menu select                  # Tab twice gives a menu you move through with arrows
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' # Tab ignores upper/lower case

# ---- handy options ----
setopt AUTO_CD             # type a folder name alone to go into it
setopt HIST_IGNORE_SPACE   # a command starting with a space isn't saved to history

# ---- smarter up/down arrows: search history by what you've typed ----
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# ---- my shortcuts ----
alias update='sudo pacman -Syu'
alias dots='cd ~/dotfiles'
alias reload='source ~/.zshrc'
mkcd() { mkdir -p "$1" && cd "$1"; }   # make a folder and go into it

# ---- plugins (syntax highlighting must stay last) ----
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ---- yazi: browse files, and land in the folder you were in when you quit ----
y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# ---- git shortcuts ----
alias gs='git status'
alias ga='git add'
alias gc='git commit -m'
alias gp='git push'
alias lg='lazygit'

# ---- Windows drive shortcuts (only inside WSL) ----
if [[ -d /mnt/c ]]; then
  # your Windows user folder (C:\Users\<you>), asked from Windows once per terminal
  winhome() {
    if [[ -z "${WINHOME:-}" ]]; then
      local p
      p="$(cd /mnt/c && /mnt/c/Windows/System32/cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')"
      export WINHOME="$(wslpath "$p")"
    fi
    print -r -- "$WINHOME"
  }
  # c drive  -> go to your Windows user folder
  # c yazi   -> browse it in yazi
  c() {
    case "$1" in
      drive|"") cd "$(winhome)" ;;
      yazi|y)   y "$(winhome)" ;;
      *)        echo "usage: c drive | c yazi" ;;
    esac
  }
fi

# ---- sundae logo: once per terminal window ----
# not again on reload, in tmux panes, inside nvim, or in a shell opened from another shell
if [[ -z "$SUNDAE_LOGO_SHOWN" && -z "$TMUX" && -z "$NVIM" ]]; then
  export SUNDAE_LOGO_SHOWN=1
  fastfetch
fi
