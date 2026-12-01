# Keybinding Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a KEYBIND section to slowy's Super+I settings that rebinds Hyprland shell actions from live `hyprctl binds -j` data, persists overrides in JSON, and re-applies them after reload.

**Architecture:** A pure JS helper module converts Qt key events and Hyprland bind JSON into chord strings, identities and Lua statements. A QML singleton owns the JSON store and the `hyprctl eval` apply path. The settings page renders live binds and captures new chords. A small Lua shim labels global-shell binds so the live bind list has readable names.

**Tech Stack:** QtQuick / Quickshell QML, Quickshell `FileView`/`JsonAdapter`/`Process`, Hyprland 0.57.2 Lua config + `hyprctl eval`, Node.js asserts for pure helpers.

**Spec:** `docs/superpowers/specs/2026-11-29-keybinding-settings-design.md`

## Global Constraints

- `~/.config/quickshell/slowy` is a symlink into this repo; QML edits here are live immediately.
- `~/.config/hypr` is a **copy**, not a symlink: the Lua shim must be written to both `hypr/hyprland.lua` in this repo and `/home/arfyslowy/.config/hypr/hyprland.lua`.
- Override store: `~/.config/demonshot/keybinds.json`, written via `JsonAdapter` with `Qt.callLater`, same pattern as `settings/Rules.qml`.
- Only binds with `description` starting `shell:` are editable; exclude `shell:launcherInterrupt` and `shell:launcherArm` from the editable list.
- Never write to `keybinds.lua` or `user.lua`. Never call `hyprctl reload` as part of a settings edit.
- Canonical chord order: `SUPER`, `CTRL`, `ALT`, `SHIFT`, then key, joined with `" + "`.

## Review Focus

- A Super chord carries `shell:launcherInterrupt` siblings; `hl.unbind(chord)` removes them, so replay siblings or tap-Super stops opening the launcher — Task 1 `siblingsOf` test, Task 4 manual tap-Super check.
- A target chord already used by a non-reconstructible bind (`exec_cmd`, Lua function); rebinding onto it silently kills that action — Task 1 `conflictsOf` test, Task 4 manual capture-rejection check.
- Hyprland reload wipes runtime binds, so overrides must be replayed on `configreloaded` — Task 5 manual reload check.
- `hyprctl binds -j` returns bad JSON or fails; the page must show an error and leave the override store untouched — Task 1 `parseBinds` test, Task 2 `refresh` error state.
- Qt modifier/key encoding (Ctrl+Alt+Delete, F1, Down, Escape) must produce exactly the chord Hyprland accepts — Task 1 `qtMods`/`qtKey` tests, Task 4 manual capture check.

---

### Task 1: Pure keybinding helpers and tests

**Files:**
- Create: `quickshell/slowy/prefs/keybinds.js`
- Test: `quickshell/slowy/prefs/keybinds.test.js`

**Interfaces:**
- Consumes: nothing.
- Produces: CommonJS module with `parseBinds(text)`, `keyName(key)`, `modmaskNames(mask)`, `chord(mods, key)`, `decode(mask, key)`, `qtMods(modifiers)`, `qtKey(code, text)`, `identity(bind)`, `label(bind)`, `isEditable(bind)`, `luaFor(bind)`, `flagsFor(bind)`, `unbindStmt(chord)`, `bindStmt(chord, lua, flags)`, `siblingsOf(binds, chord, exceptId)`, `conflictsOf(binds, chord, exceptId)`.

- [ ] **Step 1: Write the failing test**

```js
const k = require("./keybinds.js");
const assert = require("assert");
assert.deepStrictEqual(k.modmaskNames(64 | 4 | 8 | 1), ["SUPER", "CTRL", "ALT", "SHIFT"]);
assert.strictEqual(k.decode(64, "I"), "SUPER + I");
assert.strictEqual(k.decode(12, "Delete"), "CTRL + ALT + Delete");
assert.strictEqual(k.keyName("i"), "I");
assert.deepStrictEqual(k.qtMods(0x10000000 | 0x08000000 | 0x02000000), ["SUPER", "ALT", "SHIFT"]);
assert.strictEqual(k.qtKey(0x49, "I"), "I");
assert.strictEqual(k.qtKey(0x01000030, ""), "F1");
assert.strictEqual(k.qtKey(0x01000015, ""), "Down");
assert.strictEqual(k.qtKey(0x20, " "), "space");
assert.strictEqual(k.qtKey(0x01000020, ""), null); // modifier key itself
assert.strictEqual(k.qtKey(0x0100ffff, ""), null);
assert.strictEqual(k.parseBinds("not json").length, 0);
const b = { description: "shell:settings", modmask: 64, key: "I", repeat: true, non_consuming: false, release: false, locked: false };
assert.strictEqual(k.identity(b), "shell:settings");
assert.strictEqual(k.label(b), "settings");
assert.strictEqual(k.identity({ description: "shell:launcherInterrupt" }), null);
assert.strictEqual(k.luaFor(b), 'hl.dsp.global("shell:settings")');
assert.strictEqual(k.flagsFor(b), '{ release = false, repeating = true, locked = false, non_consuming = false, description = "shell:settings" }');
assert.strictEqual(k.unbindStmt("SUPER + I"), 'hl.unbind("SUPER + I")');
assert.strictEqual(
  k.bindStmt("SUPER + P", k.luaFor(b), k.flagsFor(b)),
  'hl.bind("SUPER + P", hl.dsp.global("shell:settings"), { release = false, repeating = true, locked = false, non_consuming = false, description = "shell:settings" })'
);
const binds = [b, { description: "shell:launcherInterrupt", modmask: 64, key: "I", repeat: false, non_consuming: true, release: false, locked: false }];
assert.strictEqual(k.siblingsOf(binds, "SUPER + I", "shell:settings").length, 1);
assert.strictEqual(k.conflictsOf(binds, "SUPER + I", "shell:settings").length, 0);
assert.strictEqual(k.conflictsOf([{ dispatcher: "HL.Dispatcher(exec_cmd)", modmask: 64, key: "P" }], "SUPER + P", "shell:settings").length, 1);
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `node quickshell/slowy/prefs/keybinds.test.js`
Expected: FAIL, module not found.

- [ ] **Step 3: Implement the helpers**

`modmaskNames` reads bits SHIFT=1, CTRL=4, ALT=8, SUPER=64 and emits them in canonical order. `decode` = `chord(modmaskNames(mask), keyName(key))` where `chord` joins with `" + "`. `qtMods` maps Qt bitmasks SHIFT=0x02000000, CTRL=0x04000000, ALT=0x08000000, META=0x10000000 to the same names. `qtKey` accepts A–Z (0x41–0x5a), 0–9 (0x30–0x39), F1–F12 (0x01000030+), space 0x20, Return 0x01000004, Escape 0x01000000, Tab 0x01000001, Backspace 0x01000003, Delete 0x01000007, arrow keys 0x01000012–0x01000015, Comma 0x2c, Period 0x2e, Minus 0x2d, Equal 0x3d, Backslash 0x5c; returns `null` for anything else. `identity` returns the `shell:*` description except the two launcher plumbing names, otherwise `null`. `flagsFor` emits the fixed field order shown in the test. `siblingsOf` returns editable binds on the chord except `exceptId`; `conflictsOf` returns non-reconstructible binds on the chord. `parseBinds` catches JSON errors and returns `[]`.

- [ ] **Step 4: Run the test to verify it passes**

Run: `node quickshell/slowy/prefs/keybinds.test.js`
Expected: PASS, no output.

- [ ] **Step 5: Commit**

```bash
git add quickshell/slowy/prefs/keybinds.js quickshell/slowy/prefs/keybinds.test.js
git commit -m "test: pin keybinding chord helpers"
```

---

### Task 2: Keybinds singleton (store, live bind list, apply)

**Files:**
- Create: `quickshell/slowy/settings/Keybinds.qml`
- Test: manual QML load check in Task 4.

**Interfaces:**
- Consumes: all helpers from Task 1 via `import "../prefs/keybinds.js" as K`.
- Produces: singleton `Keybinds` with `readonly property var binds`, `readonly property var readonlyBinds`, `readonly property string error`, `readonly property var overrides`, `function refresh()`, `function chordOf(bind)`, `function label(bind)`, `function set(id, to)`, `function clear(id)`, `function resetAll()`, `function applyAll()`.

- [ ] **Step 1: Write the singleton skeleton with the JSON store**

Create `pragma Singleton` with `id: root`, `FileView` at `Quickshell.env("HOME") + "/.config/demonshot/keybinds.json"`, `blockLoading: true`, `watchChanges: true`, `onFileChanged: this.reload()`, `onAdapterUpdated: Qt.callLater(file.writeAdapter)`, `onLoadFailed` on `FileViewError.FileNotFound` writes the adapter. `JsonAdapter { id: adapter; property var overrides: ({}) }`, exposed as `readonly property var overrides: adapter.overrides`. `Component.onCompleted: file.waitForJob()`. No other members yet.

- [ ] **Step 2: Verify the QML file parses**

Run: `qs -c /home/arfyslowy/.config/quickshell/slowy/shell.qml --dry-run` if the installed Quickshell supports `--dry-run`; otherwise skip to the load check in Task 4.
Expected: no syntax error mentioning `Keybinds.qml`.

- [ ] **Step 3: Implement refresh, labels and chord lookup**

`refresh()` runs `Process { command: ["hyprctl", "binds", "-j"] }` with `StdioCollector`, parses via `K.parseBinds(text)`, sets `error = "hyprctl binds failed"` on empty output or parse failure, filters `binds` to `K.isEditable(bind)`, and puts the rest in `readonlyBinds` (mouse and submap binds excluded; the two launcher plumbing globals excluded) with a short reason string per row. `chordOf(bind)` returns `(adapter.overrides[K.identity(bind)]?.to) ?? K.decode(bind.modmask, bind.key)`. `label(bind)` returns `K.label(bind)`.

- [ ] **Step 4: Implement set/clear/resetAll and applyAll**

`set(id, to)` finds the bind by `K.identity`, returns early if missing; rejects when `K.conflictsOf(root.binds, to, id).length > 0` by setting `error` to `"chord in use"`; otherwise stores `{ from, to, lua: K.luaFor(bind), flags: K.flagsFor(bind), sourceSiblings: K.siblingsOf(root.binds, from, id), targetSiblings: K.siblingsOf(root.binds, to, id) }` in `adapter.overrides[id]`, clears `error`, then calls `applyAll()`. `clear(id)` deletes the key and applies. `resetAll()` assigns `{}` and applies. `applyAll()` builds one Lua string per override: `K.unbindStmt(from)`, `K.unbindStmt(to)`, deduplicated `K.bindStmt` for each sibling with its own chord/lua/flags, then `K.bindStmt(to, lua, flags)`; sends it with `Quickshell.execDetached(["hyprctl", "eval", lines.join("; ")])`. Use `Object.assign({}, adapter.overrides)` before mutating so the adapter sees a new value.

- [ ] **Step 5: Commit**

```bash
git add quickshell/slowy/settings/Keybinds.qml
git commit -m "feat: add persisted keybinding override store"
```

---

### Task 3: Label global binds in Hyprland config

**Files:**
- Modify: `hypr/hyprland.lua` (repo copy)
- Modify: `/home/arfyslowy/.config/hypr/hyprland.lua` (live copy, identical text)

**Interfaces:**
- Consumes: nothing.
- Produces: every `hl.bind` using `hl.dsp.global(name)` carries `description = name` in `hyprctl binds -j`.

- [ ] **Step 1: Add the shim after the package.loaded cache block, before the monitor line**

Insert exactly this block into both files:

```lua
-- settings label binds from hyprctl binds -j: carry the global shortcut name into the bind description
local rawGlobal = hl.dsp.global
local rawBind   = hl.bind
local globalNames = setmetatable({}, { __mode = "k" })
function hl.dsp.global(name)
    local d = rawGlobal(name)
    globalNames[d] = name
    return d
end
function hl.bind(chord, dispatcher, opts)
    opts = opts or {}
    local name = globalNames[dispatcher]
    if name and not opts.description then opts.description = name end
    return rawBind(chord, dispatcher, opts)
end
```

- [ ] **Step 2: Verify the shim with a throwaway bind**

Run:

```bash
hyprctl eval 'hl.bind("SUPER + F13", hl.dsp.global("shell:settings"))'
hyprctl binds -j | grep -A14 '"key": "F13"' | grep 'description'
hyprctl eval 'hl.unbind("SUPER + F13")'
```

Expected: the F13 bind shows `"description": "shell:settings"`; the final unbind returns `ok` and no F13 bind remains.

- [ ] **Step 3: Commit the repo copy**

```bash
git add hypr/hyprland.lua
git commit -m "feat: expose shell global names as bind descriptions"
```

---

### Task 4: KEYBIND section in settings UI

**Files:**
- Modify: `quickshell/slowy/prefs/Prefs.qml:23-26` (sections and hints)
- Modify: `quickshell/slowy/prefs/Prefs.qml` after the LOGIN page (new page and capture component)

**Interfaces:**
- Consumes: `Keybinds` from Task 2 and helpers from Task 1 via `import "../keybinds.js" as K`.
- Produces: a user-visible `KEYBIND` section where rows can be captured, reset, and reset all.

- [ ] **Step 1: Register the section**

Append `"KEYBIND"` to `readonly property var sections` and a short hint (for example `"click a chord, then press keys · esc cancel · backspace reset"`) to `hints` at the matching index.

- [ ] **Step 2: Add the page and rows**

Add `Page { k: 12; caption: "keybind · shell actions · live hyprland binds" }` after the LOGIN page. On `onVisibleChanged: if (visible) Keybinds.refresh()`. Inside a `BentoCard { title: "actions"; span: 2 }`, show `Lb { text: Keybinds.error || "super + i stays bound to settings until you change it" }` and a `Repeater { model: Keybinds.binds }`, each row using `SettingRow { label: Keybinds.label(modelData) }` with: current chord `Lb`, a focusable capture control showing `Keybinds.chordOf(modelData)`, and a reset control calling `Keybinds.clear(K.identity(modelData))`. Add one `Act` calling `Keybinds.resetAll()`. Below it, add `BentoCard { title: "read only"; span: 2 }` with a `Repeater { model: Keybinds.readonlyBinds }` rendering `SettingRow { label: modelData.label; hint: modelData.reason }` so non-global binds are visible but not editable.

- [ ] **Step 3: Implement the capture control**

Define a `component KeyCap` near the page: `property string id`, `property string chord`, `activeFocusOnTab: true`, a visible red dot while `activeFocus`, `TapHandler` forces focus, and `Keys.onPressed: e => { const mods = K.qtMods(e.modifiers); const key = K.qtKey(e.key, e.text); if (e.key === Qt.Key_Escape) { stage.forceActiveFocus(); e.accepted = true; return; } if (e.key === Qt.Key_Backspace) { Keybinds.clear(root.id); stage.forceActiveFocus(); e.accepted = true; return; } if (!mods.length || !key) return; Keybinds.set(root.id, K.chord(mods, key)); stage.forceActiveFocus(); e.accepted = true; }`. Set `root.id` from `K.identity(modelData)` and `root.chord` from `Keybinds.chordOf(modelData)`.

- [ ] **Step 4: Manual verification**

Run: `qs -p /home/arfyslowy/.config/quickshell/slowy -d` is already running; hot reload picks up the QML edit. Then verify: Super+I → down to KEYBIND shows rows labelled `settings`, `quick`, `power`, etc.; capture `settings` to `SUPER + F13`, press it to open settings, press Super alone to confirm the launcher still opens, press Backspace on the row to reset, and try capturing onto `SUPER + P` (a bind with a non-reconstructible dispatcher) and confirm it is rejected with `"chord in use"`.

- [ ] **Step 5: Commit**

```bash
git add quickshell/slowy/prefs/Prefs.qml
git commit -m "feat: add keybinding section to settings"
```

---

### Task 5: Re-apply overrides at shell start and after Hyprland reload

**Files:**
- Modify: `quickshell/slowy/shell.qml:82-87` (hypr function)

**Interfaces:**
- Consumes: `Keybinds.applyAll()` from Task 2.
- Produces: overrides survive shell restart and `hyprctl reload`.

- [ ] **Step 1: Add the call**

In `function hypr()`, add `Keybinds.applyAll()` after `Theme.apply()`.

- [ ] **Step 2: Manual verification**

Run: `hyprctl reload`, then press the chord chosen in Task 4 and confirm settings opens. Restart the shell with `rice restart` from a terminal and confirm the same chord still works. Reset the override afterwards so the session is left in its original state.

- [ ] **Step 3: Commit**

```bash
git add quickshell/slowy/shell.qml
git commit -m "feat: restore keybinding overrides after reload"
```
