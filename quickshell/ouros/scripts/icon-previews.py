#!/usr/bin/env python3
"""Print one JSON line per installed icon pack: {"id", "name", "icons": [file paths]} with the same
app icons from each, so the settings window can show them side by side."""
import json
import os

DIRS = [os.path.expanduser("~/.local/share/icons"), "/usr/share/icons"]
PACKS = ["Colloid-Teal", "Fluent-teal", "Tela", "Papirus", "Tela-nord", "Colloid", "Breeze"]
WANT = [  # each slot: names to try, first found wins
    ["system-file-manager", "org.kde.dolphin", "folder"],
    ["utilities-terminal", "org.kde.konsole", "com.mitchellh.ghostty"],
    ["google-chrome", "web-browser", "firefox"],
    ["visual-studio-code", "code", "vscode", "com.visualstudio.code"],
    ["accessories-calculator", "org.kde.kalk", "kcalc"],
    ["preferences-system", "systemsettings"],
    ["multimedia-video-player", "vlc"],
    ["folder-music", "folder-documents", "folder"],
]


def index(root):
    """Every .svg/.png in the pack by icon name, from one walk (a recursive glob per name took 35 s for 7 packs)."""
    found = {}
    for d, _, files in os.walk(root, followlinks=True):   # glob's ** followed links too (packs symlink their size folders)
        for f in files:
            name, ext = os.path.splitext(f)
            if ext in (".svg", ".png"):
                found.setdefault(name, []).append(f"{d}/{f}")
    return found


def find(icons, names):
    for name in names:
        hits = [h for h in icons.get(name, []) if "/symbolic" not in h and "-symbolic" not in h and "/actions/" not in h]
        if hits:
            hits.sort(key=lambda p: (0 if "scalable" in p else 1 if "/48" in p or "48/" in p else 2, len(p)))
            return hits[0]
    return None


for pack in PACKS:
    root = next((f"{d}/{pack}" for d in DIRS if os.path.isfile(f"{d}/{pack}/index.theme")), None)
    if not root:
        continue
    name = pack
    for line in open(f"{root}/index.theme", encoding="utf-8", errors="ignore"):
        if line.startswith("Name="):
            name = line[5:].strip()
            break
    found = index(root)
    icons = [p for p in (find(found, w) for w in WANT) if p]
    print(json.dumps({"id": pack, "name": name, "icons": icons}), flush=True)
