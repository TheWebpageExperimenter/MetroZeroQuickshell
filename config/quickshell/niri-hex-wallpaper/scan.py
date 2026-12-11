#!/usr/bin/env python3
import json
import pathlib
import sys
from urllib.parse import urlparse, unquote

folder = pathlib.Path(sys.argv[1]).expanduser()
state_file = pathlib.Path(sys.argv[2]).expanduser()
extensions = {".png", ".jpg", ".jpeg", ".bmp"}
files = sorted(
    (p for p in folder.iterdir() if p.is_file() and p.suffix.lower() in extensions),
    key=lambda p: p.name.casefold(),
)
current = ""
try:
    current = state_file.read_text().strip()
except OSError:
    pass
if current.startswith("file://"):
    current = unquote(urlparse(current).path)
items = [{"name": p.name, "path": p.resolve().as_uri()} for p in files]
valid_paths = {p.resolve().as_posix(): p.resolve().as_uri() for p in files}
if current not in valid_paths:
    current = items[0]["path"] if items else ""
else:
    current = valid_paths[current]
print(json.dumps({"items": items, "current": current}, ensure_ascii=False))
