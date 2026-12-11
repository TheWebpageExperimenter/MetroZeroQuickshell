#!/usr/bin/env python3
"""Small, bounded playerctl adapter for the Hex HUD music panel."""
import json
import shutil
import subprocess
import sys


def run_playerctl(player, *args):
    cmd = ["playerctl"]
    if player:
        cmd.append("--player=" + player)
    cmd.extend(args)
    try:
        result = subprocess.run(cmd, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.DEVNULL, timeout=2.0, check=False)
        return result.stdout.strip() if result.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def metadata(player, key):
    return run_playerctl(player, "metadata", "--format", "{{" + key + "}}")


def query():
    if not shutil.which("playerctl"):
        print(json.dumps({"ok": False, "error": "playerctl is not installed"}))
        return
    try:
        listing = subprocess.run(["playerctl", "--list-all"], text=True,
                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                 timeout=2.0, check=False)
    except (OSError, subprocess.TimeoutExpired):
        print(json.dumps({"ok": False, "error": "Media service unavailable"}))
        return
    players = [p.strip() for p in listing.stdout.splitlines() if p.strip()]
    if not players:
        print(json.dumps({"ok": False, "error": "No MPRIS player detected"}))
        return

    selected = None
    selected_status = ""
    for player in players:
        status = run_playerctl(player, "status")
        if status.lower() == "playing":
            selected, selected_status = player, status
            break
        if selected is None and status:
            selected, selected_status = player, status
    if selected is None:
        print(json.dumps({"ok": False, "error": "No responsive media player"}))
        return

    title = metadata(selected, "title") or "Unknown track"
    artist = metadata(selected, "artist") or "Unknown artist"
    album = metadata(selected, "album") or ""
    art = metadata(selected, "mpris:artUrl") or ""
    length_raw = metadata(selected, "mpris:length")
    try:
        length = float(length_raw)
        if length > 100000:
            length /= 1000000.0  # MPRIS reports track length in microseconds.
    except (TypeError, ValueError):
        length = 0.0
    try:
        position = float(run_playerctl(selected, "position") or 0.0)
    except ValueError:
        position = 0.0
    display_name = selected.split(".")[0].replace("_", " ").replace("-", " ").title()
    payload = {
        "ok": True,
        "playerId": selected,
        "source": display_name or "Media player",
        "title": title,
        "artist": artist,
        "album": album,
        "artUrl": art,
        "status": selected_status or "Stopped",
        "position": max(0.0, position),
        "length": max(0.0, length),
    }
    print(json.dumps(payload, ensure_ascii=False))


def action(args):
    if len(args) < 2:
        return 2
    player, operation = args[0], args[1]
    if not player:
        return 3
    if operation in ("play-pause", "previous", "next"):
        command = [operation]
    elif operation == "volume-up":
        command = ["volume", "0.05+"]
    elif operation == "volume-down":
        command = ["volume", "0.05-"]
    elif operation == "seek" and len(args) >= 3:
        try:
            seconds = max(0.0, float(args[2]))
        except ValueError:
            return 4
        command = ["position", str(seconds)]
    else:
        return 5
    cmd = ["playerctl", "--player=" + player, *command]
    try:
        return subprocess.run(cmd, stdout=subprocess.DEVNULL,
                              stderr=subprocess.DEVNULL, timeout=3.0,
                              check=False).returncode
    except (OSError, subprocess.TimeoutExpired):
        return 6


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] == "query":
        query()
        raise SystemExit(0)
    if sys.argv[1] == "action":
        raise SystemExit(action(sys.argv[2:]))
    raise SystemExit(2)
