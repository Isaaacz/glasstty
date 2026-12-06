<div align="center">

# glasstty

**A glassy, wallpaper-driven desktop for [niri](https://github.com/YaLTeR/niri) on Fedora.**

Quickshell notch · pywal colours everywhere · translucent windows · a lock screen you can shape

glasstty turns niri into a complete desktop: a notch that opens into a
Control Centre, windows of frosted glass, and one palette — taken from your
wallpaper — on everything from the terminal to the folder icons, the login
and the lock screen. It installs next to GNOME without touching it, and
everything is set from its own Settings window, with live previews.

[![checks](https://github.com/Isaaacz/glasstty/actions/workflows/checks.yml/badge.svg)](https://github.com/Isaaacz/glasstty/actions/workflows/checks.yml)

[Changelog](CHANGELOG.md) · [Updating and rollback](docs/UPDATING.md) · [Technical details (pt-BR)](docs/DETALHES.md)

<img src="docs/assets/hero.webp" alt="glasstty: Files and a terminal, translucent, tinted by the wallpaper" width="100%">

</div>

## One wallpaper, one palette

Pick a wallpaper and the whole desktop follows it, live: the notch, window
borders, the terminal, GTK apps (backgrounds **and** folder icons), Spotify,
VS Code, the login and the lock screen. No app has to be reopened.

<div align="center">
<img src="docs/assets/recolor.webp" alt="Changing the wallpaper recolours every open window" width="80%">
</div>

<table>
  <tr>
    <td><img src="docs/assets/red.webp" alt="Red palette"></td>
    <td><img src="docs/assets/grey.webp" alt="Grey palette"></td>
  </tr>
</table>

## Features

- **Notch shell (Quickshell):** clock, media with a cava visualiser, notifications, OSDs, launcher (`Super+Space`, or the search icon on the bar), workspace map.
- **Control Centre (`Super+D`):** quick toggles (incl. one that makes every window opaque), player, calendar, your profile with the notifications folded under it, a wallpaper grid, system gauges, colours, a sound mixer (each app's volume and the output; a second click on the volume knob) and a page to save and switch whole looks ("rices").
- **Palettes per wallpaper:** each wallpaper offers several palettes (vivid, soft, from one part of the picture, complementary, light…); click any colour to change it. The choice is remembered for that wallpaper.
- **Glass:** every window is slightly translucent with the wallpaper blurred behind it; the terminal and GTK apps use real translucent backgrounds with sharp text. Steam games open fullscreen and stay fully opaque.
- **Live theming:** pywal palette pushed to GTK 3/4 (incl. libadwaita), Qt, kitty, Spotify (Catppuccin layout via spicetify), VS Code and the folder icons, all without restarting apps.
- **Login and lock:** SDDM with the [thyx](https://github.com/rccyx/thyx) theme and a matching lock screen, both following the wallpaper. Twelve layout styles (some inspired by [qylock](https://github.com/Darkkal44/qylock)) and options for the clock, password, blur and more, with a live preview; the login draws the same face as the lock screen. When idle, the screen fades to dark for 20 s before it locks. Low battery warns at 20, 10 and 5 %.
- **Settings:** window effects (transparency, blur, gaps, border, shadow, animations), notch, bar and lock screen. Appearance changes show live and are kept with *Apply*, or undone with *Discard*.
- **Exit screen (`Super+Shift+E`):** a full-screen, blurred goodbye with lock, suspend, log out, restart and shut down.
- **Capture (`Print`, `Super+Shift+S`):** a GNOME-style capture screen — area, screen or window, photo or video.
- **Game mode:** turns itself on with a Steam game: the game's name, FPS, CPU and GPU in the bar (MangoHud, OpenGL games too), an overlay over the game (`Super+Shift+G`), notices kept quiet, a summary when you quit, the performance profile and no glass behind games. See [docs/modo-jogo.md](docs/modo-jogo.md).
- **Displays (`Super+P`):** laptop only, extend, mirror or external only, from the notch.
- **Devices:** a card when you plug in a USB or Bluetooth device, and the battery of connected ones in the bar. Power profile changes (a laptop's performance key) show in the notch too.
- **Terminal extras (opt-in):** a git-aware prompt in the wallpaper's colours, eza/bat/zoxide/fzf, a fastfetch greeting and a card when a long command ends; Settings › System › Terminal.
- **Rices:** `rice salvar NAME` / `rice usar NAME` store and switch complete looks (shell settings, icons, login layout, wallpaper) as git branches.
- **GNOME stays untouched:** everything is scoped to the niri session; GNOME keeps its own theme and settings.

<table>
  <tr>
    <td><img src="docs/assets/control-center.webp" alt="Control Centre"></td>
    <td><img src="docs/assets/colors.webp" alt="Manual colours"></td>
  </tr>
  <tr>
    <td><img src="docs/assets/stacking.webp" alt="Stacked windows"></td>
    <td><img src="docs/assets/palettes.webp" alt="Palette variations for one wallpaper"></td>
  </tr>
</table>

### The lock screen

Twelve layouts to start from — some in the spirit of [qylock](https://github.com/Darkkal44/qylock)'s
themes — and every piece adjustable: background and blur, the clock (position,
height, size, weight, font, colour, seconds, date), the password (side, height,
line or glass box, card, your photo), a message of your own, music and battery.
A preview stays pinned while you change things.

<div align="center">
<img src="docs/assets/lock-styles.webp" alt="Six of the lock screen styles" width="100%">
</div>

<table>
  <tr>
    <td width="45%"><img src="docs/assets/settings-lock.webp" alt="Settings, Lock tab, with the style drawer open"></td>
    <td><img src="docs/assets/exit.webp" alt="Exit screen"><br><img src="docs/assets/capture.webp" alt="Capture screen"></td>
  </tr>
</table>

## Cards from the notch

`notch` sends a card that drops out of the notch — green, amber, red or
plain — for builds, deploys and coding agents (in the spirit of
[drip](https://github.com/jrnxf/drip), which does this on a MacBook's notch).
Every notification drops out of the notch this way, up to three stacked
under it, with a ring for the time left (hover to stop it, right click to put
a card away). Cards also land in the Control Centre's history.

```bash
notch ok "Build passed" "12 s"
notch fail "e2e failed" "3 tests"
git log -1 --format='%s%n%an' | notch info          # first line = title, rest = detail
notch run make test                                 # result and duration, keeps the exit status
notch warn "Deploy to prod?" --yes Deploy --no Cancel && ./deploy.sh
notch ok "Report ready" --open ./report.html --button "View report"
id=$(notch info "Building…" --print-id); make; notch ok "Built" --replace "$id"
```

A question waits up to a minute and exits 0 (yes), 1 (no) or 2 (no answer).
For **Claude Code**, add this to `~/.claude/settings.json`: a card comes out
when Claude needs you or finishes, and clicking it brings its terminal back.

```json
{
  "hooks": {
    "Notification": [{ "hooks": [{ "type": "command", "command": "command -v notch >/dev/null && notch hook claude || true" }] }],
    "Stop":         [{ "hooks": [{ "type": "command", "command": "command -v notch >/dev/null && notch hook claude || true" }] }]
  }
}
```

## Keybindings

| Keys | Action |
|---|---|
| `Super+D` | Control Centre |
| `Super+P` | Displays: laptop only, extend, mirror, external only |
| `Super+Shift+G` | Performance overlay over the game |
| `Super+B` | Hide / show the bar |
| `Super+Space` | Launcher |
| `Super+W` | Wallpaper picker |
| `Super+T` / `Super+E` | Terminal (kitty) / Files |
| `Super+←/→/↑/↓` | Move focus |
| `Super+Shift+←/→` | Move the window left / right |
| `Super+Alt+←/→` | Stack / unstack the window with its neighbour |
| `Super+J` | Cycle the column width (⅓ · ½ · ⅔ · full) |
| `Super+F` / `Super+Shift+F` | Maximise to the edges / fullscreen |
| `Super+Shift+Tab` | niri Overview |
| `Super+1…0` | Workspaces |
| `Super+Tab` | Workspace map |
| `Super+C` / `Super+V` | Close window / toggle floating |
| `Super+L` | Lock |
| `Super+Shift+E` | Exit screen (log out, restart, shut down) |
| `Super+Shift+S` / `Print` | Capture screen: area, screen or window, photo or video (GNOME-style) |
| `Super+,` | Shell settings |
| `Super+K` | Every shortcut, read live from `config.kdl` |

`home/.config/niri/config.kdl` is the source of truth: `Super+K` lists every
bind from it, and CI checks that each key in this table exists there.

## Requirements

- **Fedora 45** (the installer uses dnf; the configs work elsewhere with `--no-packages`, untested).
- **niri 26.04** and **Quickshell 0.3** (the installer gets both; Quickshell from the `errornointernet/quickshell` COPR).
- **A GPU with OpenGL**: niri does not run on software rendering. In a virtual
  machine that means a virgl GPU (`virtio-vga-gl`), not plain VGA.
- About **400 MB of RAM** for the shell and niri together.
- GNOME can stay installed: niri becomes one more session on the login screen.

## Install

Tested on **Fedora 45** with **niri 26.04** and **Quickshell 0.3**.

```bash
git clone https://github.com/Isaaacz/glasstty.git ~/Projetos/glasstty
cd ~/Projetos/glasstty
./install-niri.sh
```

The script enables the Quickshell COPR, installs the packages in
`packages/fedora-niri.txt` (asks for sudo once) and pywal with `pipx`, symlinks
the configs into `~/.config` and copies the wallpapers to `~/Pictures/wallpapers`.
Log out and pick **niri** on the login screen.

Nothing of yours is deleted or overwritten: a file, folder or symlink in the
way is moved to `*.bak-<date>`, files you already have (templates, launchers,
commands) are left alone, and the script ends with a summary of what it did,
moved and kept. It is safe to run again, and if it stops it says where.

In a terminal it asks which optional parts to add, suggesting what fits your
machine: **fonts** (Symbols Nerd Font), **wallpapers**, **spotify** (theme via
spicetify, suggested if Spotify is installed), **vscode** (suggested if VS Code
is installed) and **sddm** (the thyx login screen; off unless you ask, and it
only installs it — switching from GDM stays your step). It checks that the
packages really installed before going on, and keeps a log in
`~/.cache/glasstty/`.

- `./install-niri.sh --dry-run` shows every step without changing anything.
- `--yes` takes the suggestions without asking; `--minimal` installs the core only.
- `--with spotify,sddm` / `--without wallpapers` pick parts directly.
- `--no-packages` skips dnf/pipx (configs only).
- `./uninstall-niri.sh` removes only what is glasstty's (links into the repo,
  unchanged copies, files the shell generated) and puts your backups back;
  a copy you edited is kept. It also takes `--dry-run`.
- To update or go back to an earlier version, see [docs/UPDATING.md](docs/UPDATING.md).
- `tests/verify-install.sh` checks an install without changing anything; see
  [docs/TESTING.md](docs/TESTING.md) for the test steps.

Optional extras, each documented in [docs/DETALHES.md](docs/DETALHES.md):
the SDDM/thyx login (`./sddm-thyx.sh`), Spotify theming (spicetify) and
VS Code theming.

## Known limitations

- Only tested on **Fedora 45**; other distributions need their own packages.
- `satty` (editing a screenshot from its notification) and `hyprpicker` are
  not in Fedora 45: install them yourself if you want them. The capture
  screen works without either.
- The lock screen's card and photo, music and battery apply to the lock
  screen only; everything else reaches the login (SDDM/thyx) too.
- Screen mirroring is a copy in a window (`wl-mirror`): niri has no mirroring
  of its own yet.
- Spotify theming needs the Spotify **Flatpak installed for your user** and
  [spicetify](https://spicetify.app) (see [docs/DETALHES.md](docs/DETALHES.md)).
- Device batteries in the bar need the device to report one: many 2.4 GHz
  gaming mice (their USB receiver) do not.
- The installer has not been tried on an account with a heavily customised
  GNOME yet ([docs/TESTING.md](docs/TESTING.md) has the steps).

## Credits

glasstty started as a niri port of [pocket-dots](https://github.com/diegoMalagrida/pocket-dots)
by Diego Malagrida, and much of the shell and scripts still comes from it, so
the project keeps its licence: **GPL-3.0** (see [LICENSE](LICENSE)).
Spotify theme: [Catppuccin for spicetify](https://github.com/catppuccin/spicetify) (MIT).
Login theme: [thyx](https://github.com/rccyx/thyx) (MIT).
Lock screen layouts partly inspired by [qylock](https://github.com/Darkkal44/qylock) (GPL-3.0); no code or art was copied.
