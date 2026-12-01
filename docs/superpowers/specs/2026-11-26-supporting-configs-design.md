# Supporting configs for slowy-env — design

## Intent
Make `slowy-env` a complete source for the current desktop: copy the configs that
make the slowy shell run into the repo as real files, so a fresh checkout has
them. No live config is changed, and no install script is added yet.

## Goals
- Copy the missing support configs into the repo with the same layout as
  `~/.config`, so they can later be copied into place verbatim.
- Document in the README which repo dir maps to which config location.

## Non-goals
- No symlinks in the repo or in `~/.config`.
- No auto-installer (user will ask for it separately).
- No commit/push, no reload of the running shell or compositor.

## Constraints
- `hypr/user.lua` is machine-specific (monitor names, bspwm keybind port). It is
  copied because it is part of the current setup, but flagged in the README as
  the file to edit first on another machine.
- GTK css, terminal configs, `rice.json`, and the SDDM theme are already in the
  repo under `quickshell/slowy/term/` and `sddm/slowy/`; they are not copied again.
- `fontconfig/conf.d/09-Directories.conf` is an empty generated no-op; skipped.

## Approaches
- **Chosen: copy files only.** `cp -r` from the live config dirs into new
  top-level repo dirs, plus a short README table. Smallest change, matches the
  request; syncing later is manual.
- Symlink live configs into the repo — rejected: the user explicitly wants copies.
- Add an installer now — deferred: the user will instruct it separately.

## What gets copied
- `~/.config/hypr/` → `hypr/` (18 files: `hyprland.lua`, `hyprland/*.lua`,
  `scheme/*.lua`, `user.lua`, `variables.lua`, `xdph.conf`). Copied from the live
  dir, which already has the two edits missing from `my-dotfiles`.
- `~/.config/demonshot/` → `demonshot/` (4 files).
- `~/.config/quickshell/rice/` → `quickshell/rice/` (`rice`, `shell.qml`; real
  files from the `my-dotfiles` target).
- `~/.config/gtk-4.0/settings.ini` → `quickshell/slowy/term/gtk-4.0/settings.ini`
  (the only GTK setting not already in the repo; `gtk.css` there is a symlink to
  `../gtk-3.0/gtk.css` and stays as-is).

## Left to the builder
- Perform the copies, verify file counts and byte equality with the sources,
  update the README, and report. No runtime verification needed: nothing in the
  live session is touched.
