#!/usr/bin/env python3
"""steam-mangohud.py — MangoHud's launch option on every installed Steam game.

Game mode reads fps from MangoHud. MANGOHUD=1 (a flatpak override, see
docs/modo-jogo.md) covers Vulkan games only; OpenGL games need MangoHud as a
wrapper in the game's launch options, and a global LD_PRELOAD hangs Steam
(tried 2026-11-22). So this puts

    <mangohud> %command%

in the launch options of every installed game that has NONE yet. A game that
already has launch options is never touched, whatever they say; to keep one
game out, give it any launch option of your own (plain `%command%` will do).
Steam's tools (Proton, the Linux runtimes, the redistributables) are skipped.
The wrapper is harmless in Vulkan games, so there is no guessing which
graphics API a game uses.

Steam keeps localconfig.vdf in memory and writes it back when it exits, so
editing it while Steam runs would be lost: with Steam open this does nothing
and says so. It runs from steam-mangohud.timer (glasstty) at login and every
half hour, which catches the next moment Steam is closed. A backup of each
localconfig.vdf it changes is kept next to it (the last three).

    steam-mangohud.py            apply
    steam-mangohud.py --dry-run  only say what it would do
"""
import glob
import os
import re
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
# (Steam root, the wrapper as seen from inside that Steam)
ROOTS = [
    (f"{HOME}/.var/app/com.valvesoftware.Steam/.local/share/Steam",
     "/usr/lib/extensions/vulkan/MangoHud/bin/mangohud"),
    (f"{HOME}/.local/share/Steam", "mangohud"),
    (f"{HOME}/.steam/steam", "mangohud"),
]
# Games MangoHud breaks. The option is never added to them, and if it is there
# exactly as this script writes it (added before the game was listed), it is
# taken out again; an option of your own is still never touched.
# Empty: add "appid": "name" for a game that misbehaves with MangoHud.
SKIP = {
    # "appid": "name",
}
TOOL_NAME = re.compile(r"^(Proton|Steam Linux Runtime|Steamworks Common Redistributables|Steam\b)", re.I)

# ───────────── Valve's text KeyValues: parse and write back ─────────────
# A node is a list of [key, value] pairs, value being a string or a node.
# Written back in Steam's own layout (tabs, two tabs between key and value),
# which round-trips localconfig.vdf byte for byte (checked in main()).
TOKEN = re.compile(r'"((?:[^"\\]|\\.)*)"|([{}])|(//[^\n]*)')


def parse(text):
    root, stack, key = [], [], None
    node = root
    for m in TOKEN.finditer(text):
        s, brace, comment = m.groups()
        if comment is not None:
            continue
        if brace == "{":
            child = []
            node.append([key, child])
            stack.append(node)
            node, key = child, None
        elif brace == "}":
            node = stack.pop()
        elif key is None:
            key = s
        else:
            node.append([key, s])
            key = None
    return root


def dump(node, depth=0):
    out, tab = [], "\t" * depth
    for k, v in node:
        if isinstance(v, list):
            out.append(f'{tab}"{k}"\n{tab}{{\n{dump(v, depth + 1)}{tab}}}\n')
        else:
            out.append(f'{tab}"{k}"\t\t"{v}"\n')
    return "".join(out)


def child(node, key, create=False):
    for k, v in node:
        if k.lower() == key.lower() and isinstance(v, list):
            return v
    if not create:
        return None
    new = []
    node.append([key, new])
    return new


# ───────────── what is installed ─────────────
def installed_games(root):
    libs = {root}
    lf = os.path.join(root, "steamapps", "libraryfolders.vdf")
    if os.path.exists(lf):
        with open(lf, encoding="utf-8", errors="replace") as f:
            libs |= set(re.findall(r'"path"\s+"([^"]+)"', f.read()))
    games = {}
    for lib in libs:
        for acf in glob.glob(os.path.join(lib, "steamapps", "appmanifest_*.acf")):
            with open(acf, encoding="utf-8", errors="replace") as f:
                t = f.read()
            appid = re.search(r'"appid"\s+"(\d+)"', t)
            name = re.search(r'"name"\s+"([^"]*)"', t)
            if appid and not TOOL_NAME.search(name.group(1) if name else ""):
                games[appid.group(1)] = name.group(1) if name else appid.group(1)
    return games


def steam_running():
    # the client itself, Flatpak or native; not its helpers or a game's reaper
    r = subprocess.run(["pgrep", "-f", r"(/app/bin/steam|steamrt64/steam|ubuntu12_32/steam)( |$)"],
                       stdout=subprocess.DEVNULL)
    return r.returncode == 0


def wrapper_ok(root, wrapper):
    if wrapper.startswith("/usr/lib/extensions"):
        # the Flatpak extension that provides it, system or user install
        return any(glob.glob(p) for p in (
            "/var/lib/flatpak/runtime/org.freedesktop.Platform.VulkanLayer.MangoHud/*",
            f"{HOME}/.local/share/flatpak/runtime/org.freedesktop.Platform.VulkanLayer.MangoHud/*"))
    return subprocess.run(["sh", "-c", f"command -v {wrapper}"], stdout=subprocess.DEVNULL).returncode == 0


def enabled():
    # Settings › System › "FPS em todos os jogos" (on unless switched off)
    try:
        import json
        with open(f"{HOME}/.config/quickshell-rice.json", encoding="utf-8") as f:
            return json.load(f).get("gameMangohud", True) is not False
    except (OSError, ValueError):
        return True


def main():
    dry = "--dry-run" in sys.argv
    if not enabled():
        print("switched off in Settings › System: nothing changed")
        return 0
    if steam_running():
        print("Steam is open: nothing changed (it rewrites localconfig.vdf when it exits)")
        return 0
    changed_any = False
    for root, wrapper in ROOTS:
        if not os.path.isdir(os.path.join(root, "userdata")):
            continue
        if not wrapper_ok(root, wrapper):
            print(f"{root}: MangoHud is not installed for this Steam, skipped")
            continue
        option = f"{wrapper} %command%"
        games = installed_games(root)
        for cfg in glob.glob(os.path.join(root, "userdata", "*", "config", "localconfig.vdf")):
            with open(cfg, encoding="utf-8") as f:
                text = f.read()
            tree = parse(text)
            if dump(tree) != text:
                print(f"{cfg}: not in the layout this script writes, left alone")
                continue
            store = child(tree, "UserLocalConfigStore")
            if store is None:
                continue
            apps = child(child(child(child(store, "Software", True), "Valve", True), "Steam", True), "apps", True)
            added, removed = [], []
            for appid, name in sorted(games.items(), key=lambda x: x[1].lower()):
                if appid in SKIP:
                    app = child(apps, appid)
                    if app is not None:
                        mine = [p for p in app if p[0].lower() == "launchoptions" and p[1] == option]
                        for p in mine:
                            app.remove(p)
                        if mine:
                            removed.append(name)
                    continue
                app = child(apps, appid, create=True)
                if any(k.lower() == "launchoptions" for k, _ in app):
                    continue
                app.append(["LaunchOptions", option])
                added.append(name)
            if not added and not removed:
                print(f"{cfg}: nothing to change")
                continue
            if added:
                print(f"{cfg}: {'would add' if dry else 'added'} MangoHud to: " + ", ".join(added))
            if removed:
                print(f"{cfg}: {'would take' if dry else 'took'} MangoHud off (it breaks them): " + ", ".join(removed))
            if dry:
                continue
            stamp = time.strftime("%Y%m%d-%H%M%S")
            backup = f"{cfg}.bak-glasstty-{stamp}"
            with open(backup, "w", encoding="utf-8") as f:
                f.write(text)
            for old in sorted(glob.glob(f"{cfg}.bak-glasstty-*"))[:-3]:
                os.remove(old)
            tmp = cfg + ".tmp-glasstty"
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(dump(tree))
            os.chmod(tmp, os.stat(cfg).st_mode)
            os.replace(tmp, cfg)
            changed_any = True
    if changed_any:
        subprocess.run(["notify-send", "-a", "Modo jogo", "-i", "input-gaming",
                        "MangoHud nos jogos novos",
                        "O FPS aparece no modo jogo também nos jogos OpenGL."], check=False)
    return 0


if __name__ == "__main__":
    sys.exit(main())
