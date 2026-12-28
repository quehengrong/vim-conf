#!/usr/bin/env bash
# Install dependencies and link configuration, preserving existing files.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
OMZ_REV=aa66aabd6b64e90c66d9e177bcd0d8e01c0201a5
SUGGEST_REV=85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5
mode=${1:-}
case "$mode" in
  ''|--skip-packages) ;;
  -h|--help) echo 'Usage: bash zsh/install.sh [--skip-packages]'; exit 0 ;;
  *) echo "Unknown option: $mode" >&2; exit 1 ;;
esac
if [[ -n ${ZDOTDIR:-} && $ZDOTDIR != "$HOME" ]]; then
  echo 'Custom ZDOTDIR detected; unset it before using this HOME-based installer.' >&2
  exit 1
fi
if [[ $mode != --skip-packages ]]; then
  if ! command -v brew >/dev/null; then
    for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
      if [[ -x $brew_bin ]]; then eval "$("$brew_bin" shellenv)"; break; fi
    done
  fi
  if command -v brew >/dev/null; then
    brew bundle --file="$ROOT/Brewfile" --no-upgrade
  elif command -v apt-get >/dev/null; then
    SUDO=()
    if [[ $(id -u) != 0 ]]; then SUDO=(sudo); fi
    "${SUDO[@]}" apt-get update
    "${SUDO[@]}" apt-get install -y zsh git ca-certificates fzf autojump lsd
  else
    echo 'Install zsh, git, fzf, autojump and lsd using your package manager, then rerun with --skip-packages.' >&2
    echo 'On macOS install Homebrew first: https://brew.sh' >&2
    exit 1
  fi
fi
for tool in git zsh; do
  command -v "$tool" >/dev/null || { echo "Required command missing: $tool" >&2; exit 1; }
done

# Pin fresh installations; never reset an existing dependency.
checkout() {
  local url=$1 dest=$2 rev=$3
  if [[ -e $dest || -L $dest ]]; then
    echo "Keep existing dependency: $dest"
    return
  fi
  local staging
  staging=$(mktemp -d "${dest}.install.XXXXXX")
  if ! (git -C "$staging" init -q &&
        git -C "$staging" remote add origin "$url" &&
        git -C "$staging" fetch -q --depth=1 origin "$rev" &&
        git -C "$staging" checkout -q --detach FETCH_HEAD); then
    rm -rf -- "$staging"
    return 1
  fi
  mv -- "$staging" "$dest"
}
ZSH_DIR="$HOME/.oh-my-zsh"
checkout https://github.com/ohmyzsh/ohmyzsh.git "$ZSH_DIR" "$OMZ_REV"
[[ -f $ZSH_DIR/oh-my-zsh.sh ]] || { echo 'Existing Oh My Zsh installation is incomplete.' >&2; exit 1; }
mkdir -p "$ZSH_DIR/custom/plugins" "$ZSH_DIR/custom/themes"
checkout https://github.com/zsh-users/zsh-autosuggestions.git \
  "$ZSH_DIR/custom/plugins/zsh-autosuggestions" "$SUGGEST_REV"
[[ -f $ZSH_DIR/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] || {
  echo 'Existing autosuggestions installation is incomplete.' >&2; exit 1;
}

BACKUP_DIR=''
link_config() {
  local src=$1 dst=$2
  if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then
    echo "Already linked: $dst"
    return
  fi
  if [[ -e $dst || -L $dst ]]; then
    if [[ -z $BACKUP_DIR ]]; then
      mkdir -p "$HOME/.local/state/vim-conf-zsh/backups"
      BACKUP_DIR=$(mktemp -d "$HOME/.local/state/vim-conf-zsh/backups/$(date +%Y%m%d-%H%M%S).XXXXXX")
    fi
    mv -- "$dst" "$BACKUP_DIR/$(basename "$dst")"
  fi
  ln -s -- "$src" "$dst"
  echo "Linked: $dst"
}
link_config "$ROOT/themes/lcars.zsh-theme" "$ZSH_DIR/custom/themes/lcars.zsh-theme"
link_config "$ROOT/.zshrc" "$HOME/.zshrc"
[[ -z $BACKUP_DIR ]] || echo "Backup: $BACKUP_DIR"
echo 'Installed. Start with: exec zsh'
echo 'Select a Nerd Font in your terminal. Optional default shell: chsh -s "$(command -v zsh)"'
