# Supporting Configs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Copy the configs that make the current slowy desktop run into `slowy-env` as real files.

**Architecture:** Copy the live config directories into top-level repo dirs matching the `~/.config` layout; add `gtk-4.0/settings.ini` beside the existing GTK css; document the mapping in the README. Nothing in the live session is changed and no symlinks are created.

**Tech Stack:** shell `cp -r`, README markdown.

**Spec:** `docs/superpowers/specs/2026-11-26-supporting-configs-design.md`

## Global Constraints

- Copy files verbatim; no symlinks in the repo.
- Do not modify live `~/.config`, do not reload the shell or compositor.
- No install script, no commit, no push.
- `fontconfig/conf.d/09-Directories.conf` is an empty generated no-op: skip.

## Review Focus

- `hypr/user.lua` is machine-specific (monitor names, bspwm bindings): copied verbatim and flagged in the README as the first file to edit on another machine.
- Live `hypr/` already has the two edits missing from `my-dotfiles`: source the copy from `~/.config/hypr`, not from the `my-dotfiles` repo.
- GTK css already lives in `quickshell/slowy/term/` and `gtk-4.0/gtk.css` is a relative symlink to it: do not duplicate or replace it.
- `quickshell/rice/` must contain real files, not the symlink: source from the `my-dotfiles` target.
- A partial copy would look complete but fail later: verify every file byte-for-byte after copying.

---

### Task 1: Copy supporting configs into the repo

**Files:**
- Create: `hypr/` (18 files), `demonshot/` (4 files), `quickshell/rice/rice`, `quickshell/rice/shell.qml`, `quickshell/slowy/term/gtk-4.0/settings.ini`

- [ ] **Step 1: Copy the config dirs**

```bash
repo=/home/arfyslowy/Documents/project/warga-slowy/slowy-env
cp -r /home/arfyslowy/.config/hypr "$repo/hypr"
cp -r /home/arfyslowy/.config/demonshot "$repo/demonshot"
cp -r /home/arfyslowy/Documents/project/my-dotfiles/hyprland/config/quickshell/rice "$repo/quickshell/rice"
cp /home/arfyslowy/.config/gtk-4.0/settings.ini "$repo/quickshell/slowy/term/gtk-4.0/settings.ini"
```

- [ ] **Step 2: Verify byte equality and counts**

Run: `diff -rq` each source against its repo destination; `find "$repo/hypr" -type f | wc -l` must be 18, `demonshot` 4, `quickshell/rice` 2.
Expected: no differences, exact counts.

### Task 2: Document the mapping

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Add a short "Config yang dipakai" section**

List each repo dir and its `~/.config` destination, note `rice` goes in `~/.local/bin`, and flag `hypr/user.lua` as machine-specific.

- [ ] **Step 2: Verify the section renders and paths exist**

Run: `grep -n "Config yang dipakai" README.md` and `git status --short`.
Expected: section present, no unexpected tracked-file deletions.
