#!/usr/bin/env bash
# Keep the HTML renderer and browser separate from system Python and user profiles.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
case "${1:-}" in
  ''|--system-deps) ;;
  *) echo 'Usage: bash zsh/install-html-preview.sh [--system-deps]' >&2; exit 1 ;;
esac
command -v python3 >/dev/null || { echo 'Install Python 3 with venv support first.' >&2; exit 1; }
python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))' || {
  echo 'HTML screenshots require Python 3.10 or newer.' >&2; exit 1;
}
VENV="${XDG_DATA_HOME:-$HOME/.local/share}/vim-conf-zsh/html-preview-venv"
[[ -x $VENV/bin/python ]] || python3 -m venv "$VENV"
"$VENV/bin/python" -m pip --disable-pip-version-check install -r "$ROOT/requirements-html.txt"
export PLAYWRIGHT_BROWSERS_PATH="$VENV/browsers"
browser_args=(install --only-shell chromium)
[[ ${1:-} != --system-deps ]] || browser_args+=(--with-deps)
"$VENV/bin/python" -m playwright "${browser_args[@]}"
echo 'HTML screenshot renderer ready.'
