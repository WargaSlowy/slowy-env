const k = require("./keybinds.js");
const assert = require("assert");
assert.deepStrictEqual(k.modmaskNames(64 | 4 | 8 | 1), ["SUPER", "CTRL", "ALT", "SHIFT"]);
assert.strictEqual(k.decode(64, "I"), "SUPER + I");
assert.strictEqual(k.decode(12, "Delete"), "CTRL + ALT + Delete");
assert.strictEqual(k.keyName("i"), "I");
assert.deepStrictEqual(k.qtMods(0x10000000 | 0x08000000 | 0x02000000), ["SUPER", "ALT", "SHIFT"]);
assert.strictEqual(k.qtKey(0x49, "I"), "I");
assert.strictEqual(k.qtKey(0x01000030, ""), "F1");
assert.strictEqual(k.qtKey(0x0100003c, ""), "F13");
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
const source = require("fs").readFileSync(require("path").join(__dirname, "keybinds.js"), "utf8");
assert.ok(!/\bcatch\s*\{/.test(source), "QML JS parser does not support optional catch binding");
