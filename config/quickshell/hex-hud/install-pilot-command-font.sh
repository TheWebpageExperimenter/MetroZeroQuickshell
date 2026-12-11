#!/usr/bin/env bash
set -Eeuo pipefail

FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/Pilot-Command"
FONT_URL='https://dl.dafont.com/dl/?f=pilot_command'
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

for tool in curl unzip fc-cache; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: missing $tool. Install with: sudo apt install curl unzip fontconfig" >&2
    exit 2
  fi
done

mkdir -p "$FONT_DIR"
if [[ -f "$FONT_DIR/pilotcommand1_2.ttf" ]]; then
  fc-cache -f "$FONT_DIR"
  echo "Pilot Command Original is already installed: $FONT_DIR/pilotcommand1_2.ttf"
  exit 0
fi

echo 'Downloading Pilot Command by Iconian Fonts (regular/original face)...'
curl -fL --retry 3 --connect-timeout 25 --max-time 180 \
  -A 'Mozilla/5.0' "$FONT_URL" -o "$TMP_DIR/Pilot-Command.zip"
unzip -tq "$TMP_DIR/Pilot-Command.zip" >/dev/null
mkdir -p "$TMP_DIR/unpacked"
unzip -oq "$TMP_DIR/Pilot-Command.zip" -d "$TMP_DIR/unpacked"
FONT_FILE="$(find "$TMP_DIR/unpacked" -type f -iname 'pilotcommand1_2.ttf' -print -quit)"
if [[ -z "$FONT_FILE" ]]; then
  echo 'ERROR: the ZIP did not contain pilotcommand1_2.ttf (the regular/original face).' >&2
  echo 'The ZIP may have changed; no alternate style was installed.' >&2
  exit 3
fi
install -m 0644 "$FONT_FILE" "$FONT_DIR/pilotcommand1_2.ttf"
find "$TMP_DIR/unpacked" -type f \( -iname 'readme*' -o -iname 'license*' \) -exec install -m 0644 {} "$FONT_DIR/" \; 2>/dev/null || true
fc-cache -f "$FONT_DIR"
fc-match 'Pilot Command' | head -n 1
echo "Installed Pilot Command Original in $FONT_DIR"
echo 'License: Iconian Fonts donationware; non-commercial use permitted, commercial use requires a separate license.'
