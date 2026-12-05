#!/usr/bin/env bash
# tests/update-rollback.sh — update from an older release to this commit, roll
# back, and come back again, following docs/UPDATING.md step by step, in a
# throwaway HOME and a throwaway clone. Same stand-ins as sandbox-install.sh;
# nothing outside a fresh temporary folder is read or written. Runs in CI.
#
#   tests/update-rollback.sh            from the last release, v1.1.0
#
# The steps are those of the v1.1.0 layout (quickshell-rice.json linked into
# the repo); when a newer release is tagged, move `old` to it and adjust.
#
# What it tests is the COMMITTED state of this repository (HEAD): uncommitted
# changes are not in the clone.
#
# Scenarios:
#   old install    the old release installs, and you change a setting
#   update         the CHANGELOG's heads-up, the pull, the installer: your
#                  setting survives as your own file, links still point home
#   no heads-up    pulling without the heads-up step is refused by git, so
#                  your settings (still inside the clone) are not lost
#   rollback       a checkout of the old tag alone keeps the links working and
#                  your settings untouched
#   back again     the latest again, settings restored, a rerun changes nothing
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
old="v1.1.0"
root="$(mktemp -d "${TMPDIR:-/tmp}/glasstty-update.XXXXXX")"
case "$root" in "${TMPDIR:-/tmp}"/glasstty-update.*) ;; *) echo "unexpected temp dir: $root" >&2; exit 2 ;; esac
cleanup() { chmod -R u+w -- "$root" 2>/dev/null; rm -rf -- "$root"; }
trap cleanup EXIT

if ! git -C "$repo" rev-parse -q --verify "refs/tags/$old" >/dev/null; then
    echo "tag $old not found (a shallow clone? fetch the tags first)" >&2
    exit 2
fi
new="$(git -C "$repo" rev-parse HEAD)"

# Stand-ins: succeed and do nothing (fc-list reports the Nerd Font as present).
mkdir -p "$root/bin"
for c in systemctl wal niri curl fc-cache; do printf '#!/bin/sh\nexit 0\n' > "$root/bin/$c"; done
printf '#!/bin/sh\necho "Symbols Nerd Font"\n' > "$root/bin/fc-list"
printf '#!/bin/sh\necho "$HOME"\n' > "$root/bin/xdg-user-dir"
chmod +x "$root"/bin/*
export PATH="$root/bin:$PATH"

pass=0; fail=0
ok()  { printf '  \033[32m✓\033[0m %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf '  \033[31m✗\033[0m %s\n' "$1"; fail=$((fail + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

clone="$root/clone"
git clone -q "$repo" "$clone"
git -C "$clone" -c advice.detachedHead=false checkout -q "$old"
inst() { "$clone/install-niri.sh" --no-packages --no-fonts --yes "$@" > "$root/out.txt" 2>&1; }
setting() {   # setting KEY -> its value in ~/.config/quickshell-rice.json
    python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' \
        "$HOME/.config/quickshell-rice.json" "$2" 2>/dev/null
}
set_setting() {   # set_setting KEY VALUE (through the link, if it is one)
    python3 -I - "$HOME/.config/quickshell-rice.json" "$1" "$2" <<'PY'
import json, sys
p, k, v = sys.argv[1:4]
d = json.load(open(p)) if open(p).read().strip() else {}
d[k] = float(v)
open(p, "w").write(json.dumps(d, indent=2))
PY
}
cfg() { echo "$HOME/.config/$1"; }
points_home() { [ "$(readlink -f "$(cfg "$1")")" = "$clone/home/.config/$1" ]; }

# ───────────────────────────── the main path ─────────────────────────────
export HOME="$root/home"; mkdir -p "$HOME"

echo "old install ($old)"
inst; rc=$?
check "the old installer exits 0" '[ $rc -eq 0 ]'
check "quickshell points into the clone" 'points_home quickshell'
check "the old layout links quickshell-rice.json into the repo" '[ -L "$(cfg quickshell-rice.json)" ]'
set_setting notifSeconds 9.5
check "you change a setting (notifSeconds 9.5)" '[ "$(setting x notifSeconds)" = "9.5" ]'

echo "update to $(git -C "$repo" rev-parse --short HEAD), as docs/UPDATING.md says"
# The CHANGELOG's heads-up: copy the settings out of the clone, give git its
# file back (the old link wrote your settings into it), then pull.
cp --remove-destination "$(readlink -f "$(cfg quickshell-rice.json)")" "$(cfg quickshell-rice.json)"
git -C "$clone" checkout -q -- home/.config/quickshell-rice.json
git -C "$clone" -c advice.detachedHead=false checkout -q "$new"; rc=$?
check "the pull goes through" '[ $rc -eq 0 ]'

inst; rc=$?
check "the new installer exits 0" '[ $rc -eq 0 ]'
check "your settings are now a file of your own" '[ -f "$(cfg quickshell-rice.json)" ] && [ ! -L "$(cfg quickshell-rice.json)" ]'
check "and keep your change" '[ "$(setting x notifSeconds)" = "9.5" ]'
check "the installer moved nothing of yours aside" '! ls "$(cfg quickshell-rice.json)".bak-* >/dev/null 2>&1'
check "quickshell still points into the clone" 'points_home quickshell'
check "niri config still points into the clone" 'points_home niri/config.kdl'
check "new pieces are linked (the shell file in ~/.bashrc.d)" '[ -L "$HOME/.bashrc.d/glasstty.bash" ]'
check "the clone stays clean" '[ -z "$(git -C "$clone" status --porcelain)" ]'

echo "rollback to $old (a checkout alone)"
cp "$(cfg quickshell-rice.json)" "$(cfg quickshell-rice.json).before-rollback"
git -C "$clone" -c advice.detachedHead=false checkout -q "$old"
check "quickshell still resolves" '[ -d "$(cfg quickshell)" ] && [ -f "$(cfg quickshell)/shell.qml" ]'
check "niri config still resolves" '[ -f "$(cfg niri/config.kdl)" ]'
check "the shell now runs the old files" '[ "$(git -C "$clone" rev-parse HEAD)" = "$(git -C "$repo" rev-parse "$old^{commit}")" ]'
check "your settings file was not touched" '[ ! -L "$(cfg quickshell-rice.json)" ] && [ "$(setting x notifSeconds)" = "9.5" ]'

echo "back to the latest"
git -C "$clone" -c advice.detachedHead=false checkout -q "$new"
inst; rc=$?
cp "$(cfg quickshell-rice.json).before-rollback" "$(cfg quickshell-rice.json)"
check "the installer exits 0" '[ $rc -eq 0 ]'
check "your setting is back" '[ "$(setting x notifSeconds)" = "9.5" ]'
inst; rc=$?
check "a rerun changes nothing" '[ $rc -eq 0 ] && grep -q "installed or updated: 0" "$root/out.txt"'
"$clone/uninstall-niri.sh" > "$root/out.txt" 2>&1; rc=$?
check "uninstall exits 0" '[ $rc -eq 0 ]'
check "and leaves your settings in place" '[ -f "$(cfg quickshell-rice.json)" ] && [ "$(setting x notifSeconds)" = "9.5" ]'

# ───────────────────── the failure the heads-up prevents ─────────────────────
echo "update without the heads-up step"
export HOME="$root/home2"; mkdir -p "$HOME"
git -C "$clone" -c advice.detachedHead=false checkout -q "$old"
inst
set_setting notifSeconds 9.5
git -C "$clone" -c advice.detachedHead=false checkout -q "$new" 2>"$root/git.txt"; rc=$?
check "git refuses the pull" '[ $rc -ne 0 ] && grep -q "would be overwritten" "$root/git.txt"'
check "so your settings are still there" '[ "$(setting x notifSeconds)" = "9.5" ]'
git -C "$clone" checkout -q -- home/.config/quickshell-rice.json   # leave the clone as found

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
