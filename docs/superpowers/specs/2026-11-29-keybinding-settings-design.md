# Keybinding settings in slowy (Super+I)

## Intent

People using the rice should be able to change a key chord from the settings panel instead of editing `~/.config/hypr/hyprland/*.lua` by hand. A change must survive Hyprland reload and shell restart, and must override the shipped default without deleting it.

## Goals / non-goals / anti-goals

- Goals: list the bindings Hyprland currently has; change the chord of a binding; reset to the shipped chord; apply immediately.
- Non-goals: creating brand-new dispatchers that do not exist in the config, editing mouse bindings, editing submap bindings.
- Anti-goals: a hardcoded action catalogue in QML; rewriting the user's `keybinds.lua`/`user.lua`; forcing a full `hyprctl reload` on every edit (it flashes the screen and resets hover state).

## Constraints found

- `~/.config/quickshell/slowy` is a symlink into this repo, but `~/.config/hypr` is a **copy**. A loader added to Hyprland config must be applied to both this repo and the live copy.
- `hyprctl binds -j` lists real keyboard binds, but global-shell dispatchers come back as `HL.Dispatcher(global)` with an opaque numeric `arg`. Verified on Hyprland 0.57.2. `hyprctl globalshortcuts -j` gives names/descriptions but no id to join on.
- `hl.bind`, `hl.unbind` and `hl.dsp.global` work through `hyprctl eval` at runtime (verified with a throwaway `SUPER+F13` bind, removed afterwards).
- Setting a `description` on a bind is visible in `hyprctl binds -j`. A tiny wrapper in `hyprland.lua` can attach the global-shortcut name as the description automatically, so the settings UI does not need a hand-maintained list.
- Several Super chords carry an extra `launcherInterrupt` bind. `hl.unbind(chord)` removes every bind on the chord, so those sibling binds must be restored or tap-Super breaks.

## Approaches considered

1. Curated action list in QML, store JSON, re-apply via `hyprctl eval` from `shell.qml`. Smallest, but only listed actions can be edited and the list drifts from the Lua config.
2. **Read live binds from `hyprctl binds -j`, override by chord. Chosen.** No QML catalogue; what you see is what Hyprland actually loaded. Costs: needs the description shim in `hyprland.lua`, and unknown dispatcher kinds are read-only.
3. Generate a Lua override file sourced by Hyprland. Most faithful to the config, but requires a config edit to source it and a reload on every change.

## Decided design

### Singletons and files

- New singleton `settings/Keybinds.qml`, same persistence pattern as `Rules.qml`: `FileView` + `JsonAdapter` on `~/.config/demonshot/keybinds.json`, write deferred with `Qt.callLater`. Shape: `overrides: { "<identity>": { from, to, lua, siblings } }`.
  - `identity` = bind `description` when present, otherwise `dispatcher|arg|submap`.
  - `lua` = Lua expression that recreates the dispatcher. Only bindings whose `description` is a `shell:*` name are editable: verified on Hyprland 0.57.2 that `exec_cmd` and other dispatchers expose only an opaque numeric `arg` in `binds -j`, so they cannot be reconstructed. Every other row is shown as read-only.
  - `siblings` = Lua expressions of the other binds that shared `from` at capture time, replayed after `hl.unbind(from)`.
- New pure helpers `prefs/keybinds.js` + `keybinds.test.js` (Node asserts, same style as `slots.js`): build a Hypr chord string from Qt modifiers/key, decode `modmask`+`key` from `binds -j` into a readable chord, build the identity, decide editability.

### Hyprland config shim

In `hyprland.lua`, before the `require("hyprland.*")` calls, wrap `hl.dsp.global` so each produced dispatcher is remembered, and wrap `hl.bind` so a bind using it gets `description = "<shell:name>"` unless the caller supplied one. Apply to the repo copy and to the live `~/.config/hypr/hyprland.lua`. No descriptions are hardcoded per bind.

### Apply path

- `Keybinds.applyAll()` iterates overrides and issues one `hyprctl eval` per override: unbind `from`, unbind `to` (to clear a stale override), rebind siblings of `from`, rebind `to` with the stored dispatcher expression and the original flags.
- Called from `shell.qml`'s `hypr()` after `Theme.apply()`; therefore runs at shell start and after every `configreloaded`, the same way monitors and borders are restored today.
- Saving from settings calls `applyAll()` directly; no reload.

### UI

- Append `KEYBIND` to `Prefs.qml`'s `sections` and a hint to `hints`; add `Page { k: 12 }` using the existing `BentoCard` / `SettingRow` / `Lb` / `Num` primitives.
- On opening the section, run `hyprctl binds -j` once through `Process` + `StdioCollector`; render keyboard binds in the empty submap with readable label, current chord and a capture control.
- Capture: focusable control takes `Keys.onPressed`, accepts the event, and encodes modifiers + key via `keybinds.js`. Escape cancels, Backspace removes the override. Overrides are written and applied immediately.
- Read-only rows show why (unsupported dispatcher kind). A "reset all" action clears the JSON and re-applies.
- Keyboard navigation stays consistent: Up/Down change section, Tab/Left/Right move between controls; the capture control swallows keys while active.

### Failure modes

- If `hyprctl binds -j` fails, the page shows an error and keeps existing overrides intact.
- If a stored `lua` expression no longer names a registered global shortcut, `hyprctl eval` reports an error; the override stays in JSON and can be reset from the UI. No destructive write to config files.
- Overrides apply only while the shell is running (the shell is the applier). This is acceptable: the settings UI itself is part of the shell.

## Verification

- `node quickshell/slowy/prefs/keybinds.test.js` for encoding/decoding and identity rules.
- Manual: Super+I → KEYBIND → change `shell:settings` to another chord → invoke it → `hyprctl reload` → invoke it again → reset. Also check tap-Super still opens the launcher after overriding a Super chord.
