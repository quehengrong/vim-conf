# Portable interactive configuration. Machine-specific additions: ~/.zshrc.local.
[[ -o interactive ]] || return

# Homebrew on Apple Silicon / Intel and Linuxbrew.
if (( ! $+commands[brew] )); then
  for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x $_brew ]]; then
      eval "$("$_brew" shellenv)"
      break
    fi
  done
fi
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/bin" $path)
[[ -d $HOME/.fzf/bin ]] && path=("$HOME/.fzf/bin" $path)
export PATH

export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_THEME=lcars
zstyle ':omz:update' mode disabled
plugins=(git autojump)
if [[ -r $ZSH/oh-my-zsh.sh ]]; then
  source "$ZSH/oh-my-zsh.sh"
else
  autoload -Uz compinit && compinit
  PROMPT='%F{cyan}%~%f %# '
fi

HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000
# SHARE_HISTORY handles incremental writes; do not combine INC_APPEND_HISTORY.
unsetopt INC_APPEND_HISTORY INC_APPEND_HISTORY_TIME
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS HIST_VERIFY

if (( $+commands[lsd] )); then
  alias ls='lsd' ll='lsd -l' la='lsd -a' lla='lsd -la' lt='lsd --tree'
else
  alias ll='ls -l' la='ls -a' lla='ls -la'
fi
if (( $+commands[nvim] )); then
  alias vim='nvim'
  export EDITOR=nvim VISUAL=nvim
else
  export EDITOR=vim VISUAL=vim
fi
alias ,rc='${EDITOR} ~/.zshrc'
alias ,source='source ~/.zshrc'

# Preserve the existing CLI preferences when the tools are installed.
(( $+commands[codex] )) && alias codex='codex --yolo'
(( $+commands[claude] )) && alias claude='claude --dangerously-skip-permissions'
(( $+commands[agy] )) && alias agy='agy --dangerously-skip-permissions'

# Initialize fzf once; support distro packages older than fzf 0.48 too.
if (( $+commands[fzf] )); then
  export FZF_DEFAULT_OPTS='--height 60% --layout=reverse --border --info=inline'
  export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window up:4:hidden:wrap --bind 'ctrl-/:toggle-preview' --header 'Ctrl-/ preview'"
  if (( $+commands[pbcopy] )); then
    FZF_CTRL_R_OPTS+=" --bind 'ctrl-y:execute-silent(printf %s {2..} | pbcopy)+abort' --header 'Ctrl-/ preview | Ctrl-Y copy'"
  elif [[ -n $WAYLAND_DISPLAY ]] && (( $+commands[wl-copy] )); then
    FZF_CTRL_R_OPTS+=" --bind 'ctrl-y:execute-silent(printf %s {2..} | wl-copy)+abort' --header 'Ctrl-/ preview | Ctrl-Y copy'"
  elif [[ -n $DISPLAY ]] && (( $+commands[xclip] )); then
    FZF_CTRL_R_OPTS+=" --bind 'ctrl-y:execute-silent(printf %s {2..} | xclip -selection clipboard)+abort' --header 'Ctrl-/ preview | Ctrl-Y copy'"
  fi
  if _fzf_init=$(fzf --zsh 2>/dev/null); then
    eval "$_fzf_init"
  else
    _fzf_dirs=(/usr/share/doc/fzf/examples /usr/share/fzf /usr/share/fzf/shell)
    (( $+commands[brew] )) && _fzf_dirs=("$(brew --prefix)/opt/fzf/shell" $_fzf_dirs)
    _fzf_dirs=("$HOME/.fzf/shell" $_fzf_dirs)
    for _fzf_dir in $_fzf_dirs; do
      if [[ -r $_fzf_dir/key-bindings.zsh ]]; then
        [[ -r $_fzf_dir/completion.zsh ]] && source "$_fzf_dir/completion.zsh"
        source "$_fzf_dir/key-bindings.zsh"
        break
      fi
    done
  fi
fi
unset _brew _fzf_init _fzf_dirs _fzf_dir

# Load after widgets from Oh My Zsh and fzf have been installed.
[[ -r $ZSH/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source "$ZSH/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"

[[ -r $HOME/.zshrc.local ]] && source "$HOME/.zshrc.local"
true
