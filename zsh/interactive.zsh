# Shared enhancements, also usable from an existing ~/.zshrc after fzf setup.
[[ -o interactive ]] || return
typeset -g VIM_CONF_ZSH_PREVIEW="${${(%):-%x}:A:h}/preview.sh"
export VIM_CONF_ZSH_PREVIEW

if (( $+commands[fzf] )); then
  export FZF_CTRL_T_OPTS="--preview 'bash \"\$VIM_CONF_ZSH_PREVIEW\" {}' --preview-window 'right:60%:wrap' --bind 'ctrl-/:toggle-preview'"
fi

# Restore bindings if an existing configuration reloaded Oh My Zsh/fzf.
if [[ -n ${_VIM_CONF_ZSH_WIDGETS_LOADED:-} ]] && (( $+functions[enable-fzf-tab] )); then
  enable-fzf-tab
fi

autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
for _vim_conf_map in emacs viins; do
  # CSI and application-cursor sequences used by different terminals.
  bindkey -M "$_vim_conf_map" '^[[A' up-line-or-beginning-search
  bindkey -M "$_vim_conf_map" '^[OA' up-line-or-beginning-search
  bindkey -M "$_vim_conf_map" '^[[B' down-line-or-beginning-search
  bindkey -M "$_vim_conf_map" '^[OB' down-line-or-beginning-search
  bindkey -M "$_vim_conf_map" '^X^E' edit-command-line
done
unset _vim_conf_map

if [[ -z ${_VIM_CONF_ZSH_WIDGETS_LOADED:-} ]]; then
  # fzf-tab must follow compinit/fzf completion and precede widget wrappers.
  if (( $+commands[fzf] )) && [[ -r ${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/fzf-tab/fzf-tab.plugin.zsh ]]; then
    zstyle ':completion:*' menu no
    zstyle ':completion:*:descriptions' format '[%d]'
    zstyle ':completion:*:git-checkout:*' sort false
    zstyle ':completion:*:git-switch:*' sort false
    zstyle ':fzf-tab:complete:cd:*' fzf-preview 'bash "$VIM_CONF_ZSH_PREVIEW" "$realpath"'
    source "${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/fzf-tab/fzf-tab.plugin.zsh"
  fi

  [[ -r ${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
    source "${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"

  # Syntax highlighting is the final plugin to load.
  [[ -r ${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
    source "${ZSH:-$HOME/.oh-my-zsh}/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  typeset -g _VIM_CONF_ZSH_WIDGETS_LOADED=1
fi
true
