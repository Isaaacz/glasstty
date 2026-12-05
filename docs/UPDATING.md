# Updating and rollback

glasstty is installed as **links into your clone**: `~/.config/quickshell`,
`~/.config/niri/config.kdl`, `~/.config/kitty` and the rest point into
`~/Projetos/glasstty`. Updating is therefore pulling the clone; going back is
checking out an older version of it. Your own state never lives in the clone.

## What is yours and survives every update

| File | What it is |
|---|---|
| `~/.config/quickshell-rice.json` | Every Settings choice (created on first start) |
| `~/.config/niri/local.kdl` | Your own niri rules, included last by `config.kdl` |
| `~/.config/niri/efeitos*.kdl` | Window effects, rewritten by Settings › Appearance |
| `~/.local/state/glasstty/` | Terminal switches, palette choices per wallpaper |
| `~/.cache/wal/` | The current palette (regenerated from the wallpaper) |
| `*.bak-<date>` next to a config | Something of yours the installer moved aside |

Before a big update, a copy of the first two is all you need:

```bash
cp ~/.config/quickshell-rice.json ~/.config/quickshell-rice.json.before-update
cp ~/.config/niri/local.kdl ~/.config/niri/local.kdl.before-update 2>/dev/null
```

## Update

```bash
cd ~/Projetos/glasstty
git status                 # should be clean; if not, see "Local changes" below
git pull
./install-niri.sh          # links new files, installs new packages; safe to re-run
```

1. **Read the top of [CHANGELOG.md](../CHANGELOG.md) first.** A "Heads-up
   before you pull" says when something needs a step before the pull. For
   example, `quickshell-rice.json` stopped being a link into the repo. With an
   old install your settings were written inside the clone, so `git pull`
   refuses to run ("local changes would be overwritten"). Copy them out, give
   git its file back, then pull:

   ```bash
   cp --remove-destination "$(readlink -f ~/.config/quickshell-rice.json)" ~/.config/quickshell-rice.json
   git -C ~/Projetos/glasstty checkout -- home/.config/quickshell-rice.json
   ```

   (`tests/update-rollback.sh` runs exactly this path, from v1.1.0.)
2. The shell reloads by itself when its files change. niri reloads
   `config.kdl` live. Log out and back in only if the CHANGELOG says so.
3. `tests/verify-install.sh` checks the result without changing anything.

To see what an update would change before taking it:

```bash
git fetch
git log --oneline HEAD..origin/main
```

## Roll back

Every release is a git tag (`git tag` lists them: `v1.0`, `v1.1.0`, …).

```bash
cp ~/.config/quickshell-rice.json ~/.config/quickshell-rice.json.before-rollback
cd ~/Projetos/glasstty
git checkout v1.1.0        # or a commit id from `git log --oneline`
```

That is all: the links stay the same, they now point at the older files, and
the shell reloads into them. Do not re-run the older version's installer
unless you need to: up to v1.1.0 it still linked `quickshell-rice.json` into
the repo, and would move yours aside to `*.bak-<date>`.

Your Settings file is kept, but an older version rewrites it with only the
options it knows the first time it saves, so options added later would be
lost. That is what the copy above is for. Put it back when you
return to the latest version:

```bash
git checkout main && git pull && ./install-niri.sh
cp ~/.config/quickshell-rice.json.before-rollback ~/.config/quickshell-rice.json
```

If an update leaves the shell broken (no bar, no notch), restart it from a
terminal (`Super+T`):

```bash
pkill -x qs; niri msg action spawn -- qs --no-duplicate
```

If even niri does not start, pick **GNOME** on the login screen, roll back as
above, and log into niri again.

## Local changes

If you edited files inside the clone, `git status` shows them and `git pull`
may refuse to run. Keep them on a branch of your own, or set them aside and
re-apply them after the pull:

```bash
git stash          # set aside
git pull
git stash pop      # re-apply; fix any conflicts git reports
```

Machine-specific niri rules belong in `~/.config/niri/local.kdl`, outside the
clone, where they never get in the way of an update.

## Remove

`./uninstall-niri.sh` removes only what is glasstty's (links into the repo,
unchanged copies, files the shell generated), puts your `*.bak-<date>` files
back and keeps anything you edited. `--dry-run` shows the plan first. Your
`quickshell-rice.json` is left in place.
