#!/usr/bin/env bash
# Keep previews bounded; never read devices, sockets or FIFOs.
set -eu
target=${1:-.}
[[ $target = /* ]] || target="./$target"
if [[ -d $target ]]; then
  if command -v lsd >/dev/null 2>&1; then
    lsd -la --color=always -- "$target" | head -n 80
  else
    ls -la -- "$target" | head -n 80
  fi
elif [[ -f $target && -r $target ]]; then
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
