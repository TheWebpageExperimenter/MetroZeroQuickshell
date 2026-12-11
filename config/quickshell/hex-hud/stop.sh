#!/usr/bin/env bash
set -Eeuo pipefail
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/aero-reference"
for item in frame hud; do
  pidfile="$STATE/$item.pid"
  [[ -s "$pidfile" ]] || continue
  pid="$(cat "$pidfile" 2>/dev/null || true)"
  if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
    kill "$pid" 2>/dev/null || true
  fi
  rm -f "$pidfile"
done
echo 'Aero reference surfaces stopped.'
