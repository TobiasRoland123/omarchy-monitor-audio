#!/bin/bash

set -euo pipefail

REPO_RAW_URL="${OMARCHY_MONITOR_AUDIO_RAW_URL:-https://raw.githubusercontent.com/TobiasRoland123/omarchy-monitor-audio/main}"
BIN_DIR="${HOME}/.local/bin"
TARGET_BIN="${BIN_DIR}/omarchy-monitor-audio-volume"
BINDINGS_FILE="${HOME}/.config/hypr/bindings.lua"
BEGIN_MARKER="-- BEGIN omarchy-monitor-audio"
END_MARKER="-- END omarchy-monitor-audio"

SCRIPT_DIR=""
if [[ -n ${BASH_SOURCE[0]:-} && -f ${BASH_SOURCE[0]} ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fi

echo "Installing omarchy-monitor-audio..."

mkdir -p "$BIN_DIR"

if [[ -n $SCRIPT_DIR && -f "$SCRIPT_DIR/bin/omarchy-monitor-audio-volume" ]]; then
  install -m 0755 "$SCRIPT_DIR/bin/omarchy-monitor-audio-volume" "$TARGET_BIN"
else
  if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is required for remote installation." >&2
    exit 1
  fi
  tmp_bin="$(mktemp)"
  trap 'rm -f "$tmp_bin"' EXIT
  curl -fsSL "${REPO_RAW_URL}/bin/omarchy-monitor-audio-volume" -o "$tmp_bin"
  install -m 0755 "$tmp_bin" "$TARGET_BIN"
fi
echo "  -> Installed $TARGET_BIN"

if [[ ! -f $BINDINGS_FILE ]]; then
  echo "Error: $BINDINGS_FILE not found. Is this an Omarchy Hyprland setup?" >&2
  exit 1
fi

backup="${BINDINGS_FILE}.bak.$(date +%s)"
cp "$BINDINGS_FILE" "$backup"
echo "  -> Backed up bindings to $backup"

read -r -d '' BLOCK <<'EOF' || true
-- BEGIN omarchy-monitor-audio
-- Control DDC/CI-capable monitor hardware volume when selected as audio output
-- (falls back to Omarchy's default PipeWire volume for all other outputs).
o.rebind("XF86AudioRaiseVolume", "Volume up", "omarchy-monitor-audio-volume raise", { locked = true, repeating = true })
o.rebind("XF86AudioLowerVolume", "Volume down", "omarchy-monitor-audio-volume lower", { locked = true, repeating = true })
o.rebind("XF86AudioMute", "Mute", "omarchy-monitor-audio-volume mute-toggle", { locked = true })
o.rebind("ALT + XF86AudioRaiseVolume", "Volume up precise", "omarchy-monitor-audio-volume +1", { locked = true, repeating = true })
o.rebind("ALT + XF86AudioLowerVolume", "Volume down precise", "omarchy-monitor-audio-volume -1", { locked = true, repeating = true })
-- END omarchy-monitor-audio
EOF

tmp_bindings="$(mktemp)"
if grep -qF -- "$BEGIN_MARKER" "$BINDINGS_FILE"; then
  awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" -v block="$BLOCK" '
    $0 == begin { print block; skipping = 1; next }
    skipping && $0 == end { skipping = 0; next }
    !skipping { print }
  ' "$BINDINGS_FILE" >"$tmp_bindings"
else
  cat "$BINDINGS_FILE" >"$tmp_bindings"
  printf '\n%s\n' "$BLOCK" >>"$tmp_bindings"
fi
mv "$tmp_bindings" "$BINDINGS_FILE"
echo "  -> Updated $BINDINGS_FILE"

if command -v hyprctl >/dev/null 2>&1 && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  hyprctl reload >/dev/null
  errors="$(hyprctl configerrors 2>/dev/null || true)"
  if [[ -n $errors ]]; then
    echo "Warning: hyprctl configerrors reported:" >&2
    printf '%s\n' "$errors" >&2
  else
    echo "  -> Reloaded Hyprland (no config errors)"
  fi
fi

if ! command -v ddcutil >/dev/null 2>&1; then
  echo ""
  echo "Note: ddcutil is not installed yet. Install it with:"
  echo "  omarchy pkg add ddcutil"
fi

case ":${PATH}:" in
  *":${BIN_DIR}:"*) ;;
  *)
    echo ""
    echo "Note: $BIN_DIR is not currently in PATH. Make sure it is on your session PATH."
    ;;
esac

echo ""
echo "Done! Your volume keys will now control DDC/CI monitor speaker volume directly."
