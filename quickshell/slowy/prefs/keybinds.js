// chord decoding for hyprctl binds -j and Qt key events, shared by Keybinds.qml and the Node test.
"use strict";

const PLUMBING = ["shell:launcherInterrupt", "shell:launcherArm"];

function luaString(value) {
    return String(value ?? "").replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n");
}

function keyName(key) {
    const s = String(key ?? "");
    return s.length === 1 && s >= "a" && s <= "z" ? s.toUpperCase() : s;
}

function modmaskNames(mask) {
    const out = [];
    if (mask & 64) out.push("SUPER");
    if (mask & 4) out.push("CTRL");
    if (mask & 8) out.push("ALT");
    if (mask & 1) out.push("SHIFT");
    return out;
}

function chord(mods, key) {
    return [...mods, keyName(key)].filter(Boolean).join(" + ");
}

function decode(mask, key) {
    return chord(modmaskNames(mask), key);
}

function qtMods(modifiers) {
    const out = [];
    if (modifiers & 0x10000000) out.push("SUPER");
    if (modifiers & 0x04000000) out.push("CTRL");
    if (modifiers & 0x08000000) out.push("ALT");
    if (modifiers & 0x02000000) out.push("SHIFT");
    return out;
}

function qtKey(code, text) {
    if (code >= 0x41 && code <= 0x5a) return String.fromCharCode(code);
    if (code >= 0x30 && code <= 0x39) return String.fromCharCode(code);
    if (code >= 0x01000030 && code <= 0x01000057) return `F${code - 0x0100002f}`;
    if (code === 0x20) return "space";
    if (code === 0x2c) return "Comma";
    if (code === 0x2d) return "Minus";
    if (code === 0x2e) return "Period";
    if (code === 0x3d) return "Equal";
    if (code === 0x5c) return "Backslash";
    const named = {
        0x01000000: "Escape",
        0x01000001: "Tab",
        0x01000003: "Backspace",
        0x01000004: "Return",
        0x01000007: "Delete",
        0x01000012: "Left",
        0x01000013: "Up",
        0x01000014: "Right",
        0x01000015: "Down"
    };
    return named[code] ?? null;
}

function parseBinds(text) {
    try {
        const parsed = JSON.parse(text);
        return Array.isArray(parsed) ? parsed : [];
    } catch (e) {
        return [];
    }
}

function shellName(bind) {
    const d = String(bind?.description ?? "");
    return d.startsWith("shell:") ? d : null;
}

function identity(bind) {
    const name = shellName(bind);
    return name && !PLUMBING.includes(name) ? name : null;
}

function label(bind) {
    return identity(bind)?.slice(6) ?? shellName(bind)?.slice(6) ?? "";
}

function isEditable(bind) {
    return identity(bind) !== null && !bind.mouse && String(bind.submap ?? "") === "";
}

function luaFor(bind) {
    return `hl.dsp.global("${luaString(identity(bind) ?? shellName(bind))}")`;
}

function flagsFor(bind) {
    return `{ release = ${!!bind.release}, repeating = ${!!bind.repeat}, locked = ${!!bind.locked}, non_consuming = ${!!bind.non_consuming}, description = "${luaString(shellName(bind))}" }`;
}

function unbindStmt(chordText) {
    return `hl.unbind("${luaString(chordText)}")`;
}

function bindStmt(chordText, lua, flags) {
    return `hl.bind("${luaString(chordText)}", ${lua}, ${flags})`;
}

function siblingsOf(binds, chordText, exceptId) {
    return (binds ?? []).filter(b =>
        shellName(b) && decode(b.modmask, b.key) === chordText && shellName(b) !== exceptId
    );
}

function conflictsOf(binds, chordText, exceptId) {
    return (binds ?? []).filter(b =>
        !shellName(b) && identity(b) !== exceptId && decode(b.modmask, b.key) === chordText
    );
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        parseBinds, keyName, modmaskNames, chord, decode, qtMods, qtKey,
        identity, label, isEditable, luaFor, flagsFor, unbindStmt, bindStmt,
        siblingsOf, conflictsOf
    };
}
