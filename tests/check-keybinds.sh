#!/usr/bin/env bash
# tests/check-keybinds.sh — the README's keybinding table must match niri.
#
# home/.config/niri/config.kdl is the source of truth for shortcuts (Super+K
# lists every bind from it). This checks that every key written in the
# README's "Keybindings" table really is bound there, so the table cannot
# drift. Each line is ✓ or ✗; the exit code is the number of ✗.
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
readme="$repo/README.md"
conf="$repo/home/.config/niri/config.kdl"

python3 -I - "$readme" "$conf" <<'PY'
import re, sys
readme, conf = (open(p, encoding="utf-8").read() for p in sys.argv[1:3])

# the binds actually written in config.kdl's binds { } block
block = re.search(r"^binds \{(.*?)^\}", conf, re.S | re.M)
bound = set()
for line in (block.group(1) if block else "").splitlines():
    m = re.match(r"\s*([A-Za-z0-9_+]+)\s", line)
    if m and not line.lstrip().startswith("//"):
        bound.add(m.group(1).lower())

# the README's table, from "## Keybindings" to the next heading
section = re.search(r"^## Keybindings\n(.*?)(?=^## )", readme, re.S | re.M)
rows = [r for r in (section.group(1) if section else "").splitlines() if r.startswith("| `")]
NAMES = {"←": "Left", "→": "Right", "↑": "Up", "↓": "Down", ",": "Comma", "super": "Mod"}

def expand(key):
    """`Super+Shift+←/→` -> Mod+Shift+Left, Mod+Shift+Right; `Super+1…0` -> Mod+1, Mod+0."""
    *mods, last = key.split("+")
    lasts = re.split(r"[/…]", last) if len(last) > 1 and re.search(r"[/…]", last) else [last]
    out = []
    for l in lasts:
        parts = [NAMES.get(p.lower(), NAMES.get(p, p)) for p in mods] + [NAMES.get(l, l)]
        out.append("+".join(parts))
    return out

bad = 0
for row in rows:
    for key in re.findall(r"`([^`]+)`", row.split("|")[1]):
        for k in expand(key):
            if k.lower() in bound:
                print(f"  \033[32m✓\033[0m {k}")
            else:
                print(f"  \033[31m✗\033[0m {k} (README) is not bound in config.kdl")
                bad += 1
if not rows:
    print("  \033[31m✗\033[0m no keybinding table found in README.md"); bad += 1
sys.exit(bad)
PY
