# Environment
typeset -U path fpath
export PNPM_HOME="$HOME/.local/share/pnpm"
path=("$PNPM_HOME/bin" "$HOME/.local/bin" $path)
export EDITOR=nvim
export VISUAL=nvim

# History
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="$HOME/.zsh_history"
setopt HIST_FCNTL_LOCK HIST_IGNORE_ALL_DUPS HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY

# Aliases and helpers
alias ll='ls -l'
alias edit='sudo -e'

function y() {
  local tmp cwd
  tmp=$(mktemp -t yazi-cwd.XXXXX) || return
  command yazi "$@" --cwd-file="$tmp"
  cwd="$(<"$tmp")"
  if [[ -n "$cwd" && "$cwd" != "$PWD" ]]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# Completion
if (( ! $+functions[compdef] )); then
  autoload -Uz compinit
  compinit
fi

# Directory jumping and prompt
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi
if [[ "$TERM" != dumb ]] && (( $+commands[starship] )); then
  eval "$(starship init zsh)"
fi

# Autosuggestions
if [[ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  ZSH_AUTOSUGGEST_STRATEGY=(history)
  source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

# Syntax highlighting and live palette
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main)
if [[ -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

# The generated palette also sets the autosuggestion color.
typeset -gA ZSH_HIGHLIGHT_STYLES

# Re-read the generated palette only when its content changes.
autoload -Uz add-zsh-hook
function _dotfiles_theme_reload() {
  local theme="$HOME/.config/zsh/theme.zsh"
  [[ -r "$theme" ]] || return 0
  local content="$(<"$theme")"
  if [[ "$content" != "${_dotfiles_theme_content-}" ]]; then
    source "$theme"
    typeset -g _dotfiles_theme_content="$content"
  fi
}
add-zsh-hook precmd _dotfiles_theme_reload
_dotfiles_theme_reload
