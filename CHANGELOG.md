# Changelog

## Unreleased

**Added**
- A "Search" field at the top of the Control Centre opens the launcher, for
  anyone who does not know the shortcuts.

**Changed**
- Opening the notifications in the Control Centre is staged: the big profile
  leaves first and the list arrives after, instead of both cross-fading.
- The launcher moved from `Ctrl+Space` to `Super+Space`: games use
  `Ctrl+Space` (crouch + jump) and it opened the launcher mid-game.

**Fixed**
- Unplugging the TV while mirroring no longer leaves the mirror window on
  the laptop mirroring itself: with one screen left, the mirror is stopped
  and the laptop goes back to normal (also checked when the shell starts).
- The brightness button no longer vanishes from the Control Centre's right
  rail when you pick the volume or the microphone; it stays on top, lit
  while the slider drives the brightness.
- Running out of memory no longer blacks out the wallpaper: apps opened from
  the launcher and the wallpaper (swaybg) each get a systemd scope of their
  own, so when the OOM killer takes one app, systemd no longer stops the
  shell's whole scope with everything that was started from it.
- The bar no longer stays hidden after leaving a fullscreen game (focus on
  another window, or the game closed): the fullscreen state is checked
  against the window niri has focused.

## v1.2.0 — 2026-12-06

**Heads-up before you pull**
- `~/.config/quickshell-rice.json` (your Settings) is no longer kept in the
  repo nor linked from it: it is your own file now. If yours is still a link
  into the repo, your settings were being written inside the clone, and
  `git pull` refuses to run over them. Copy them out, then let git have its
  file back, then pull:
  `cp --remove-destination "$(readlink -f ~/.config/quickshell-rice.json)" ~/.config/quickshell-rice.json`
  and `git -C ~/Projetos/glasstty checkout -- home/.config/quickshell-rice.json`.
  A fresh install gets it created with the defaults on first start.
  [docs/UPDATING.md](docs/UPDATING.md) has the whole update and rollback path.
- Machine-specific niri rules go in `~/.config/niri/local.kdl`, which
  `config.kdl` includes last; nothing there touches the repo.
- New packages: `wl-mirror` (screen mirroring) and, optional for the terminal
  extras, `eza`, `bat`, `zoxide`, `fzf`. Re-run `./install-niri.sh`.

**Added**
- **Sound mixer:** a second click on the Control Centre's volume knob opens a
  page with the general volume, the output it goes to (click another to switch)
  and every app playing sound, each with its own volume and mute. Right-click
  on the knob mutes. Also `qs ipc call notch mixer`.
- **Cards from the notch:** `notch ok|warn|fail|info` shows a coloured card
  from the notch, with buttons that answer back to a script (`--yes`/`--no`),
  a click action (`--open`), `notch run` for a command's result and duration,
  cards updated in place (`--replace`), and a Claude Code hook
  (`notch hook claude`, with Claude's icon when the Claude app is installed);
  `--icon` gives any card its own icon. Inspired by jrnxf/drip.
- **Notifications drop out of the notch:** every notification is its own
  pill-shaped card; up to three stack below the notch and the rest wait in a
  counter. A ring shows the time left, hovering stops it, a right click puts
  the card away. Settings › Appearance › **Pop-ups** (live preview) sets their
  size, distance, background, colours by kind, duration, ring, how many at
  once and the animation, or switches back to the notch stretching.
- **Your bar, your order:** Appearance › Bar has an editor to drag the bar's
  modules (logo, workspaces, app name, date, game mode, devices, battery)
  between left, right and hidden, and along a row to reorder them.
- **Workspace styles:** liquid dots, numbers, roman numerals, pills, or the
  icon of the app focused on each workspace.
- **Display menu (`Super+P`):** laptop only, extend, mirror or external only,
  from the notch. Mirroring uses `wl-mirror` and keeps the pointer on the
  laptop screen.
- **Devices:** plugging or unplugging a USB or Bluetooth device shows a card
  in the notch; a bar module shows the battery of connected devices that
  report one.
- **Game mode, grown up:** it turns itself on when a Steam game starts and off
  when it ends; a performance overlay over the game (`Super+Shift+G`: fps with
  the last minute, frame time, CPU/GPU load and temperature, VRAM, RAM);
  notices stay quiet while you play (critical ones still show); a summary card
  when the game closes (time, average and minimum fps, peak temperature,
  notices missed); the game's name in the bar; a warning over the game at
  90 °C. OpenGL games report fps too: `steam-mangohud.py` adds MangoHud to the
  launch options of games that have none, only while Steam is closed, with
  backups ([docs/modo-jogo.md](docs/modo-jogo.md)).
- **Power profile card:** changing the profile from outside glasstty (a
  laptop's performance key, GNOME) shows it in the notch, following every step
  of the firmware's own profile.
- **"No transparency" quick toggle** in the Control Centre: every window fully
  opaque until you switch it back (kitty too); `qs ipc call notch opaque`.
- **Control Centre profile:** your picture as big as the album cover, greeting,
  uptime and kernel; the notifications fold into a strip that opens smoothly.
- **Terminal extras**, all off by default (Settings › System › Terminal): a
  prompt with git status and command time in the wallpaper's colours,
  eza/bat/zoxide/fzf, a compact fastfetch greeting, and a notch card when a
  long command ends with kitty in the background.
- **Control Centre extras:** `~/.local/share/glasstty/extras/*.qml` add pages
  to the System page; `qs ipc call notch extra NAME` opens one.
- **Notch dot:** `qs ipc call notch dot COLOUR COMMAND` lights a blinking dot by
  the clock for a background job; clicking it runs COMMAND.
- **Launcher goes to open windows:** picking an app that is already running
  focuses its window instead of starting it again.

**Changed**
- **The login matches the lock screen:** clock position, size, weight, colour
  and font, date, message, name, power buttons, password character and field
  style now reach the SDDM login too, updated as you change them.
- The game mode button left the Control Centre (it is automatic now); the bar
  item still turns it off by hand.
- ShellState was split into singletons (launcher, media, audio, system,
  network, notifications, Bluetooth pairing…), with no change in behaviour.
- `quickshell-rice.json` is your own file, not the repo's (see the heads-up).
- The biggest QML files were split, one piece per commit and with no change
  in behaviour: the Control Centre's notification list and profile card, six
  notch faces, the bar's workspace indicator and the launcher's rows. The
  notch's faces (size, keyboard, how long a notice stays) now live in one
  table in ShellState. Details in [docs/AUDITORIA.md](docs/AUDITORIA.md).
- System numbers (CPU, memory, disk, temperature) are sampled every 6 s
  while nothing shows them, instead of every 1.5 s; battery and charger are
  still read every 1.5 s.

**Fixed**
- Open GTK apps recolour with the wallpaper when the GTK theme setting is
  Adwaita (Fedora's default).
- A watchdog restarts the shell when its IPC wedges on "Not ready", which
  silently broke idle dimming and locking.
- Mirroring no longer hides X11 windows (Steam): the external screen is moved
  within X11's coordinate range.
- The music accent follows Spotify's covers again: remote covers are
  downloaded to the cache before their colour is read (this also silences the
  "No file name specified" warning).
- Notification rows and launcher rows no longer throw when their item
  disappears while they are on screen.
- Every visible string is translated (pt and en), and CI checks it.

**Removed**
- The installer no longer links `quickshell-rice.json` from the repo.

**Tests**
- CI lints and loads every QML file headless (`tests/qml-check.sh`), and checks
  that the keybinding table in this README exists in `config.kdl`
  (`tests/check-keybinds.sh`).
- `tests/update-rollback.sh` (CI) updates from v1.1.0 to the current commit,
  rolls back and comes back, following docs/UPDATING.md, and checks your
  settings survive every step. It found that the pull was refused after the
  old heads-up alone; the heads-up now has the missing step.
- `home/.config/quickshell/tools/i18n-check.py` (CI) fails on untranslated or unused strings.
- An optional pre-commit hook lints the QML before a commit
  (`tests/pre-commit`; see [docs/TESTING.md](docs/TESTING.md)).

**Known issues**
- The lock screen's card and photo, music and battery do not reach the login.
- MangoHud as a launch option can break a rare game; put its appid in the
  script's `SKIP` list or give the game a launch option of your own.
- The mixer names a Windows game (Wine/Proton) after the Steam game that is
  running; two such games playing sound at once both get that name.
- 2.4 GHz receivers that do not report a battery (many gaming mice) show no
  battery in the bar.

## v1.1.0 — 2026-11-23

A safer installer and a lot more to shape.

**New**
- **Lock screen you can shape:** twelve layout styles in a drawer of live
  miniatures (some inspired by qylock), and options for the background and
  blur, the clock (position, height, size, weight, font, colour, seconds,
  date format), the password (side incl. centre, height, line or glass box,
  card, your photo), a message, music and battery. A preview stays pinned in
  Settings. Blur, darkening, side, heights and the 12-hour clock reach the
  SDDM login too. The blur is a real gaussian (ImageMagick), cached.
- **Palettes per wallpaper:** up to nine variations of each wallpaper's palette
  (vivid, soft, contrast, from the centre/top/bottom, complementary, light),
  and any single colour can be changed from the Control Centre. Choices are
  remembered per wallpaper.
- **Settings redone** in the look of the menus, opening tiled with glass:
  window effects (transparency, blur, gaps, border, shadow, animations),
  sliders that drag well and take typed values, and Appearance changes that
  show live and are kept with *Apply* (or undone with *Discard*).
- **Exit screen** (`Super+Shift+E`, the power key): full-screen and blurred.
- **Capture screen** (`Print`, `Super+Shift+S`), GNOME-style: area, screen or
  window, photo or video.
- **Game mode:** FPS, CPU and GPU in the bar (MangoHud), performance profile,
  Steam games opaque and fullscreen.
- The screen fades to dark before the idle lock; low-battery warnings.

**Installer**
- Nothing of yours is overwritten: files, folders **and symlinks** in the way
  go to `*.bak-<date>`; changed systemd drop-ins are kept aside; re-running
  changes nothing.
- Optional parts (fonts, wallpapers, spotify, vscode, sddm), asked in a
  terminal or chosen with `--yes`, `--minimal`, `--with`, `--without`.
- Checks before starting and after dnf, errors that name the step and the
  command, a summary (installed, moved aside, kept, left out) and a log.
- The uninstaller removes only what is provably glasstty's and restores
  your backups.

**Fixed**
- The lock screen was black without the SDDM/thyx theme; it uses the wallpaper.
- Brightness can no longer go to 0 (the screen looked off).
- `satty`/`hyprpicker` are not in Fedora 45: dropped from the package list;
  the screenshot notice only offers *Edit* when satty exists.
- Reloading the shell no longer re-announces old notifications.

**Tests**
- `tests/sandbox-install.sh` (42 checks, on every push) and
  `tests/verify-install.sh` for a real install; a clean Fedora 45 VM run is
  recorded in `docs/TESTING.md`.

## v1.0 — 2026-11-19

The first release of glasstty: a rice for niri on Fedora.

- **Shell:** Quickshell notch with clock, media and cava, notifications, OSDs,
  launcher, workspace map and a Control Centre (player, quick toggles,
  calendar, wallpapers, system, manual colours, rices).
- **One wallpaper, one palette:** pywal colours pushed live to niri's borders,
  the shell, kitty, GTK 3/4 and libadwaita (backgrounds and folder icons), Qt,
  Spotify (Catppuccin via spicetify) and VS Code, without restarting apps.
- **Glass:** translucent windows with the wallpaper blurred behind them.
- **Login and lock:** SDDM with the thyx theme and a matching lock screen,
  both following the wallpaper.
- **Rices:** save and switch whole looks with `rice salvar` / `rice usar`
  (shell settings, icons, login layout, wallpaper) as git branches.
- **GNOME untouched:** everything is scoped to the niri session.
- **Install:** `install-niri.sh` (with `--dry-run`) and `uninstall-niri.sh`.

glasstty started as a niri port of [pocket-dots](https://github.com/diegoMalagrida/pocket-dots);
Hyprland support was removed for this release.
