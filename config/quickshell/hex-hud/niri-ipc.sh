#!/usr/bin/env bash
# Niri IPC helper: detects a live socket even when NIRI_SOCKET was not inherited.
set -Eeuo pipefail

find_niri() {
  if command -v niri >/dev/null 2>&1; then command -v niri
  elif [[ -x "$HOME/.local/bin/niri" ]]; then printf '%s\n' "$HOME/.local/bin/niri"
  elif [[ -x /usr/bin/niri ]]; then printf '%s\n' /usr/bin/niri
  else return 1; fi
}
NIRI_BIN="$(find_niri)" || { echo 'Niri CLI not found.' >&2; exit 127; }

socket_works() {
  local candidate="$1"
  [[ -n "$candidate" && -S "$candidate" ]] || return 1
  NIRI_SOCKET="$candidate" "$NIRI_BIN" msg --json workspaces >/dev/null 2>&1
}
resolve_socket() {
  local candidate runtime_dir
  candidate="${NIRI_SOCKET:-}"
  if socket_works "$candidate"; then printf '%s\n' "$candidate"; return 0; fi
  if command -v systemctl >/dev/null 2>&1; then
    candidate="$(systemctl --user show-environment 2>/dev/null | sed -n 's/^NIRI_SOCKET=//p' | head -n1 || true)"
    if socket_works "$candidate"; then printf '%s\n' "$candidate"; return 0; fi
  fi
  runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
  if [[ -d "$runtime_dir" ]]; then
    while IFS= read -r candidate; do
      if socket_works "$candidate"; then printf '%s\n' "$candidate"; return 0; fi
    done < <(find "$runtime_dir" -maxdepth 1 -type s -name 'niri.*.sock' -printf '%T@ %p\n' 2>/dev/null | sort -nr | cut -d' ' -f2-)
  fi
  return 1
}
SOCKET="$(resolve_socket)" || { echo 'No live Niri IPC socket found.' >&2; exit 4; }
case "${1:-}" in
  print-socket) printf '%s\n' "$SOCKET" ;;
  workspaces) exec env NIRI_SOCKET="$SOCKET" "$NIRI_BIN" msg --json workspaces ;;
  focus)
    number="${2:-}"
    [[ "$number" =~ ^[1-6]$ ]] || { echo 'Workspace must be 1..6.' >&2; exit 2; }
    exec env NIRI_SOCKET="$SOCKET" "$NIRI_BIN" msg action focus-workspace "$number"
    ;;
  *) echo 'Usage: niri-ipc.sh {print-socket|workspaces|focus 1..6}' >&2; exit 2 ;;
esac
