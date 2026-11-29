pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../prefs/keybinds.js" as K

Singleton {
    id: root

    property var liveBinds: []
    property var allBinds: []
    property var readonlyRows: []
    property string error: ""

    readonly property var binds: liveBinds
    readonly property var readonlyBinds: readonlyRows
    readonly property var overrides: adapter.overrides

    Component.onCompleted: file.waitForJob()

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/demonshot/keybinds.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: this.reload()
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) this.writeAdapter(); }

        JsonAdapter {
            id: adapter
            property var overrides: ({})
        }
    }

    Process {
        id: bindProc
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                const all = raw.startsWith("[") ? K.parseBinds(raw) : [];
                if (!all.length) {
                    root.error = "hyprctl binds failed";
                    root.liveBinds = [];
                    root.readonlyRows = [];
                    return;
                }
                const editable = [], readonly = [], seen = new Set();
                root.allBinds = all;
                for (const b of all) {
                    if (b.mouse || String(b.submap ?? "") !== "") continue;
                    const name = String(b.description ?? "");
                    if (name === "shell:launcherInterrupt" || name === "shell:launcherArm") continue;
                    if (K.isEditable(b)) {
                        // one row per action: tap-Super and SUPER+Space both open launcher
                        if (!seen.has(name)) { seen.add(name); editable.push(b); }
                    } else readonly.push({ label: name || K.decode(b.modmask, b.key), reason: name.startsWith("shell:") ? "launcher plumbing" : reasonOf(b) });
                }
                root.liveBinds = editable;
                root.readonlyRows = readonly;
                if (root.error === "hyprctl binds failed") root.error = "";
            }
        }
    }

    function reasonOf(b) {
        const d = String(b.dispatcher ?? "");
        return d.includes("function") ? "lua function · read only" : d.replace(/^HL\.Dispatcher\(/, "").replace(/\)$/, "") + " · read only";
    }

    function refresh() {
        bindProc.running = false;
        bindProc.running = true;
    }

    function chordOf(bind) {
        return (adapter.overrides[K.identity(bind)]?.to) ?? K.decode(bind.modmask, bind.key);
    }

    function label(bind) {
        return K.label(bind);
    }

    function run(lines) {
        if (lines.length) Quickshell.execDetached(["hyprctl", "eval", lines.join("; ")]);
    }

    function bindLines(chordText, lua, flags) {
        return K.bindStmt(chordText, lua, flags);
    }

    function siblingLines(list) {
        return (list ?? []).map(b => bindLines(K.decode(b.modmask, b.key), K.luaFor(b), K.flagsFor(b)));
    }

    function restoreLines(o) {
        const unbinds = o.previousTo ? [K.unbindStmt(o.previousTo)] : [];
        // hl.unbind is chord-wide: restore siblings of every chord this override touched
        return unbinds.concat([K.unbindStmt(o.to), K.unbindStmt(o.from), bindLines(o.from, o.lua, o.flags)], siblingLines(o.sourceSiblings), siblingLines(o.targetSiblings));
    }

    function set(id, to) {
        const bind = root.binds.find(b => K.identity(b) === id);
        if (!bind) return;
        if (K.conflictsOf(root.allBinds, to, id).length) {
            root.error = "chord in use";
            return;
        }
        const existing = adapter.overrides[id];
        const from = existing?.from ?? K.decode(bind.modmask, bind.key);
        const carried = existing ? [...new Set([...(existing.sourceSiblings ?? []), ...(existing.targetSiblings ?? [])])] : K.siblingsOf(root.allBinds, from, id);
        const all = Object.assign({}, adapter.overrides);
        all[id] = {
            from: from,
            to: to,
            previousTo: existing?.to ?? null,
            lua: existing?.lua ?? K.luaFor(bind),
            flags: existing?.flags ?? K.flagsFor(bind),
            sourceSiblings: carried,
            targetSiblings: K.siblingsOf(root.allBinds, to, id)
        };
        adapter.overrides = all;
        root.error = "";
        root.applyAll();
    }

    function clear(id) {
        const all = Object.assign({}, adapter.overrides);
        const o = all[id];
        if (!o) return;
        run([...new Set(restoreLines(o))]);
        delete all[id];
        adapter.overrides = all;
        root.error = "";
    }

    function resetAll() {
        const all = Object.assign({}, adapter.overrides);
        const lines = [];
        for (const o of Object.values(all)) lines.push(...restoreLines(o));
        run([...new Set(lines)]);
        adapter.overrides = {};
        root.error = "";
    }

    function applyAll() {
        const unbinds = [], binds = [], seen = new Set();
        for (const o of Object.values(adapter.overrides ?? {})) {
            unbinds.push(K.unbindStmt(o.from), K.unbindStmt(o.to));
            if (o.previousTo) unbinds.push(K.unbindStmt(o.previousTo));
            for (const line of siblingLines(o.sourceSiblings).concat(siblingLines(o.targetSiblings), bindLines(o.to, o.lua, o.flags))) {
                if (!seen.has(line)) { seen.add(line); binds.push(line); }
            }
        }
        run([...new Set(unbinds)].concat(binds));
    }
}
