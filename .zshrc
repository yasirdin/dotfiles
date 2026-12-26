if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

typeset -U path PATH

export ZSH="$HOME/.oh-my-zsh"
export EDITOR="nvim"
export VISUAL="nvim"

alias v="nvim"
alias vi="nvim"
alias vim="nvim"
alias p="python3"
alias g="git"
alias t="tmux"

ZSH_THEME="minimal"

plugins=(
  git
)

[ -f "$ZSH/oh-my-zsh.sh" ] && source "$ZSH/oh-my-zsh.sh"

bindkey "^[[1;3D" backward-word
bindkey "^[[1;3C" forward-word
bindkey "^[b" backward-word
bindkey "^[f" forward-word
bindkey "^[a" beginning-of-line
bindkey "^[e" end-of-line

if [ -d "$HOME/anaconda3" ]; then
  export PATH="$HOME/anaconda3/bin:$PATH"
fi

function cd_up() {
  local n=${1:-1} up=""
  [[ "$n" == <-> && "$n" -gt 0 ]] || { echo "Usage: cd.. [positive-int]" >&2; return 1; }
  while (( n-- > 0 )); do up+="../"; done
  cd "$up"
}
alias 'cd..'='cd_up'

if [ -d "/Applications/Visual Studio Code.app" ]; then
  export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
fi

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
# fzf marks its current line with colour 236, which alacritty.toml blends into
# the background, so it uses Solarized's highlight instead.
export FZF_DEFAULT_OPTS="--color=bg+:#073642"

if (( $+commands[terraform] )); then
  (( $+functions[compdef] )) || { autoload -Uz compinit && compinit; }
  autoload -U +X bashcompinit && bashcompinit
  complete -o nospace -C "${commands[terraform]}" terraform
fi

rr() {
  local root
  root=$(git rev-parse --show-toplevel) && cd "$root"
}

export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"

# Claude Code's renderer caps at 256-color whenever $TMUX is set (quantizing
# themed backgrounds to a clashing teal). Hiding $TMUX makes it emit truecolor;
# tmux still forwards it correctly thanks to the RGB terminal-overrides in .tmux.conf.
claude() { env -u TMUX -u TMUX_PANE command claude "$@"; }

# Local-only secrets and machine-specific config (not tracked in this repo).
# See ~/.zshrc.local — copy .zshrc.local.example to get started (chmod 600).
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
