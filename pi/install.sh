#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGINS_FILE="${SCRIPT_DIR}/plugins.txt"

if ! command -v pi >/dev/null 2>&1; then
  echo "Error: 'pi' command not found in PATH. Install Pi Coding Agent first." >&2
  exit 1
fi

while IFS= read -r line; do
  pkg="$(echo "$line" | sed 's/#.*//' | xargs)"
  if [[ -z "$pkg" ]]; then
    continue
  fi
  echo "==> Installing $pkg"
  pi install "$pkg"
done < "$PLUGINS_FILE"

echo
echo "Done. All Pi plugins from ${PLUGINS_FILE} have been installed."
echo "Note: If using pi-mcp-adapter, ensure \"extensions\": [\"-builtin:mcp\"] is set in ~/.pi/agent/settings.json."
