#!/usr/bin/env bash
# Keep previews bounded; never read devices, sockets or FIFOs.
set -eu
target=${1:-.}
[[ $target = /* ]] || target="$PWD/$target"

preview_image() {
  local image=$1 columns=${FZF_PREVIEW_COLUMNS:-80} rows=${FZF_PREVIEW_LINES:-24} imgcat_bin
  [[ $columns =~ ^[1-9][0-9]{0,3}$ ]] || columns=80
  [[ $rows =~ ^[1-9][0-9]{0,3}$ ]] || rows=24
  (( rows <= 1 )) || rows=$((rows - 1))
  if [[ ${TERM_PROGRAM:-} == iTerm.app && -z ${TMUX:-} && -z ${ZELLIJ:-} && ${TERM:-} != screen* && ${TERM:-} != tmux* ]]; then
    # Keep compressed PNG/JPEG data compressed, especially cached PDF pages.
    imgcat_bin=$(command -v imgcat || true)
    for imgcat_bin in "$imgcat_bin" /Applications/iTerm.app/Contents/Resources/utilities/imgcat "$HOME/Applications/iTerm.app/Contents/Resources/utilities/imgcat"; do
      if [[ -x $imgcat_bin ]] && "$imgcat_bin" -l -r -W "$columns" -H "$rows" "$image" 2>/dev/null; then
        return
      fi
    done
  fi
  if command -v chafa >/dev/null 2>&1; then
    # fzf forwards iTerm2's inline image sequences to its preview pane.
    # Multiplexers require their own passthrough setup: use symbols there.
    if [[ ${TERM_PROGRAM:-} == iTerm.app && -z ${TMUX:-} && -z ${ZELLIJ:-} && ${TERM:-} != screen* && ${TERM:-} != tmux* ]]; then
      if chafa --format=iterm --probe=off --animate=off --size="${columns}x${rows}" -- "$image" 2>/dev/null; then
        printf '\n'
        return
      fi
    fi
    if chafa --format=symbols --probe=off --animate=off --size="${columns}x${rows}" -- "$image" 2>/dev/null; then
      return
    fi
  fi
  printf 'Image preview unavailable (install chafa).\n'
  file --brief -- "$image" 2>/dev/null || true
}

preview_data() {
  local kind=$1 python_bin renderer formatted
  python_bin=$(command -v python3 || true)
  [[ -n $python_bin ]] || return 1
  renderer="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/render-data.py"
  if ! formatted=$("$python_bin" "$renderer" "$kind" "$target" 2>/dev/null); then
    printf '%s formatting unavailable; showing source.\n\n' "$kind"
    return 1
  fi
  if [[ $kind == json ]] && command -v bat >/dev/null 2>&1; then
    printf '%s\n' "$formatted" | bat --language=json --style=plain --color=always --paging=never
  elif [[ $kind == json ]] && command -v batcat >/dev/null 2>&1; then
    printf '%s\n' "$formatted" | batcat --language=json --style=plain --color=always --paging=never
  else
    printf '%s\n' "$formatted"
  fi
}

preview_html() {
  local runtime renderer image
  runtime="${XDG_DATA_HOME:-$HOME/.local/share}/vim-conf-zsh/html-preview-venv/bin/python"
  renderer="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/render-html.py"
  if [[ -x $runtime ]] && image=$("$runtime" "$renderer" "$target" 2>/dev/null) && [[ -s $image ]]; then
    preview_image "$image"
    return 0
  fi
  printf 'HTML source preview (install screenshot support with zsh/install-html-preview.sh)\n\n'
  return 1
}

preview_pdf() {
  local metadata key cache_dir render_dir
  if command -v pdftoppm >/dev/null 2>&1 && command -v chafa >/dev/null 2>&1; then
    umask 077
    cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/vim-conf-zsh/previews"
    if metadata=$(stat -f '%m:%z:%i:%c' "$target" 2>/dev/null) ||
       metadata=$(stat -c '%Y:%s:%i:%Z' "$target" 2>/dev/null); then
      key=$(printf '%s\000%s' "$target" "$metadata" | cksum | awk '{print $1 "-" $2}')
      if mkdir -p "$cache_dir" 2>/dev/null; then
        if [[ ! -s $cache_dir/$key.png ]]; then
          render_dir=$(mktemp -d "$cache_dir/.render.XXXXXX")
          trap 'rm -rf -- "$render_dir"' EXIT
          trap 'exit 130' INT
          trap 'exit 143' TERM
          if pdftoppm -q -f 1 -l 1 -singlefile -scale-to 1600 -png "$target" "$render_dir/page" 2>/dev/null &&
             [[ -s $render_dir/page.png ]]; then
            mv -f -- "$render_dir/page.png" "$cache_dir/$key.png"
          fi
          rm -rf -- "$render_dir"
          trap - EXIT INT TERM
        fi
        if [[ -s $cache_dir/$key.png ]]; then
          preview_image "$cache_dir/$key.png"
          return
        fi
      fi
    fi
  fi
  if command -v pdftotext >/dev/null 2>&1; then
    printf 'PDF first page (text preview)\n\n'
    pdftotext -f 1 -l 1 -layout -nopgbrk "$target" - 2>/dev/null | head -n 200
  else
    printf 'PDF preview unavailable (install poppler and chafa).\n'
  fi
}

if [[ -d $target ]]; then
  if command -v lsd >/dev/null 2>&1; then
    lsd -la --color=always -- "$target" | head -n 80
  else
    ls -la -- "$target" | head -n 80
  fi
elif [[ -f $target && -r $target ]]; then
  mime=$(file --brief --dereference --mime-type -- "$target" 2>/dev/null || true)
  # CSV and small JSON files are often detected as text/plain.
  case "$target" in
    *.[cC][sS][vV]|*.[tT][sS][vV]) mime=text/csv ;;
    *.[jJ][sS][oO][nN]) mime=application/json ;;
    *.[hH][tT][mM][lL]|*.[hH][tT][mM]) mime=text/html ;;
  esac
  case "$mime" in
    image/*) preview_image "$target"; exit 0 ;;
    application/pdf) preview_pdf; exit 0 ;;
    text/html|application/xhtml+xml) if preview_html; then exit 0; fi ;;
    application/json|application/ld+json) if preview_data json; then exit 0; fi ;;
    text/csv|text/tab-separated-values) if preview_data csv; then exit 0; fi ;;
    application/octet-stream|application/zip|application/x-executable|application/x-mach-binary)
      file --brief -- "$target"; exit 0 ;;
  esac
  if command -v bat >/dev/null 2>&1; then
    bat --paging=never --style=numbers --color=always --line-range=:200 -- "$target"
  elif command -v batcat >/dev/null 2>&1; then
    batcat --paging=never --style=numbers --color=always --line-range=:200 -- "$target"
  elif LC_ALL=C grep -Iq . "$target"; then
    head -n 200 -- "$target"
  else
    printf 'Empty or binary file: %s\n' "$target"
  fi
else
  printf 'Preview unavailable: %s\n' "$target"
fi
