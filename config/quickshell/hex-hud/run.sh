#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$EUID" -ne 0 ]] || { echo 'Run as your desktop user, not root.' >&2; exit 1; }
QS=""
for p in "$HOME/.local/opt/quickshell/bin/quickshell" "$HOME/.local/bin/quickshell" "$HOME/.local/bin/qs" "$HOME/src/quickshell/build/quickshell" "$HOME/src/quickshell/build/bin/quickshell"; do
  if [[ -x "$p" ]]; then QS="$p"; break; fi
done
[[ -n "$QS" ]] || QS="$(command -v quickshell || command -v qs || true)"
[[ -n "$QS" && -x "$QS" ]] || { echo 'Quickshell executable not found.' >&2; exit 2; }
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
HUD="$CONFIG_HOME/quickshell/hex-hud/shell.qml"
FRAME="$CONFIG_HOME/quickshell/aero-reference/desktop-frame.qml"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/aero-reference"
mkdir -p "$STATE"
[[ -f "$HUD" && -f "$FRAME" ]] || { echo 'HUD or desktop frame QML is missing. Run install.sh first.' >&2; exit 3; }
# Remove only previous instances using these exact configuration paths.
for pattern in "$FRAME" "$HUD"; do
  while read -r pid; do
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    cmd="$(ps -p "$pid" -o args= 2>/dev/null || true)"
    [[ "$cmd" == *"$pattern"* ]] && kill "$pid" 2>/dev/null || true
  done < <(pgrep -f -- "$pattern" 2>/dev/null || true)
done
rm -f "$STATE/frame.pid" "$STATE/hud.pid"
# Background art first (click-through Background layer), compact interactive HUD second.
nohup "$QS" -p "$FRAME" >"$STATE/frame.log" 2>&1 &
echo $! > "$STATE/frame.pid"
nohup "$QS" -p "$HUD" >"$STATE/hud.log" 2>&1 &
echo $! > "$STATE/hud.pid"
sleep 2
for item in frame hud; do
  pid="$(cat "$STATE/$item.pid")"
  if ! kill -0 "$pid" 2>/dev/null; then
    echo "ERROR: Quickshell $item surface failed. Recent log:" >&2
    tail -n 80 "$STATE/$item.log" >&2 || true
    exit 4
  fi
done
echo 'Aero reference background and Hex HUD started as Wayland layer-shell surfaces.'
echo "Frame log: $STATE/frame.log"
echo "HUD log:   $STATE/hud.log"
