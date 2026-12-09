#!/bin/bash

set -euo pipefail

TARGET_BIN="${HOME}/.local/bin/omarchy-monitor-audio-volume"
BINDINGS_FILE="${HOME}/.config/hypr/bindings.lua"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/omarchy-monitor-audio-volume"
BEGIN_MARKER="-- BEGIN omarchy-monitor-audio"
END_MARKER="-- END omarchy-monitor-audio"

echo "Uninstalling omarchy-monitor-audio..."

if [[ -f $TARGET_BIN ]]; then
  rm -f "$TARGET_BIN"
  echo "  -> Removed $TARGET_BIN"
fi

rm -rf "$STATE_DIR"

if [[ -f $BINDINGS_FILE ]] && grep -qF -- "$BEGIN_MARKER" "$BINDINGS_FILE"; then
  backup="${BINDINGS_FILE}.bak.$(date +%s)"
  cp "$BINDINGS_FILE" "$backup"
  echo "  -> Backed up bindings to $backup"

  tmp_bindings="$(mktemp)"
  awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
    $0 == begin { skipping = 1; next }
    skipping && $0 == end { skipping = 0; next }
    !skipping { print }
  ' "$BINDINGS_FILE" >"$tmp_bindings"
  # Trim trailing blank lines left behind
  sed -i -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$tmp_bindings"
  mv "$tmp_bindings" "$BINDINGS_FILE"
  echo "  -> Removed bindings from $BINDINGS_FILE"
fi

if command -v hyprctl >/dev/null 2>&1 && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  hyprctl reload >/dev/null
  echo "  -> Reloaded Hyprland"
fi

echo "Done! Default Omarchy volume bindings restored."
