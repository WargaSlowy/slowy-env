pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// house rules: ~/.config/demonshot/rules.json is the single source of truth for settings.
// Edits from Settings write the file (writeAdapter) and call the needed apply themselves. applyAll is called only by shell.qml at startup:
// the lock (lock.qml) also reads Theme to Rules, but applies nothing
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.config/demonshot"
    readonly property alias store: adapter

    // eight colors in Theme order: void crypt wine plum rose crimson ash bone
    readonly property var palettes: [
        { name: "Demon's Shot", what: "blood & bone", c: ["#0D0B0E", "#151116", "#2B1820", "#4A2236", "#B8487A", "#C7303D", "#7A6870", "#E9DFDD"] },
        { name: "Absinthe", what: "green fairy", c: ["#0B0D0B", "#121612", "#1E2A1F", "#2F4630", "#A9B85A", "#7CC24A", "#6E7A6C", "#E3E6D8"] },
        { name: "Nightshade", what: "poison bloom", c: ["#0C0B10", "#131119", "#221A30", "#3A2852", "#8E6BD8", "#B04BD6", "#706A80", "#E4DFEA"] },
        { name: "Holy Water", what: "cold blessing", c: ["#0A0C10", "#11151B", "#1A2433", "#263C57", "#5E9BD1", "#3F7FE0", "#687687", "#DDE4EA"] },
        { name: "Rust", what: "old iron", c: ["#0E0B09", "#17120F", "#2E1D14", "#4D2E1C", "#D08A3E", "#D1532A", "#7E6E62", "#EADFD3"] },
        { name: "Gilded", what: "altar gold", c: ["#0D0C0A", "#16140F", "#2E2716", "#4A3D1E", "#B88A4A", "#D9A43A", "#7A7262", "#EDE5D3"] },
        { name: "Ghost", what: "no color left", c: ["#0C0C0D", "#141416", "#26262A", "#3A3A40", "#9A9AA6", "#E9E9EE", "#6E6E76", "#E2E2E6"] }
    ]
    readonly property var pal: palettes[adapter.palette] ?? palettes[0]

    // wait for the file when the singleton is created; otherwise the first reader of store (slowy at startup) gets defaults instead of rules.json
    Component.onCompleted: file.waitForJob()

    FileView {
        id: file
        path: root.dir + "/rules.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: this.reload()
        // write once at the end of the turn; writeAdapter() on every field in a row mixes up adjacent ones (a preset changes four at once)
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) this.writeAdapter(); } // first run: file with defaults

        // defaults match the hypr config now, so the first run changes nothing
        JsonAdapter {
            id: adapter
            // Display
            property real monScale: 0      // 0 means auto, hypr decides
            property int refresh: 120
            property var monitors: ({})    // per-monitor: { "eDP-1": { scale: 0, refresh: 120 } }
            property int brightness: 62
            property bool night: false
            property int warmth: 4300
            property int gapsIn: 6
            property int gapsOut: 14
            property int border: 2
            property int rounding: 0
            property bool blur: true
            property bool shadow: true
            property bool motion: true
            property bool ultra: false   // ultra mode (setMode 0): 60 Hz and no decorations over the settings
            property bool game: false    // game mode, as in caelestia: no animations, blur, shadows, gaps or rounding, tearing (Theme.apply)
            // Colors
            property int palette: 0
            property bool paintHypr: true
            property bool paintKitty: true
            // Input as in hyprland/input.lua
            property int kbSwitch: 0      // index in switches
            property int repeatDelay: 250
            property int repeatRate: 35
            property bool natural: true
            property bool tap: true
            property bool typingOff: false
            property int scroll: 30       // % — scroll_factor 0.3
            property int sens: 0          // -100…100 → sensitivity -1…1
            property bool flat: false
            // Idle: minutes, 0 means never
            property int lockAfter: 3
            property int dpmsAfter: 5
            property int sleepAfter: 10
            property bool hibernate: true // suspend-then-hibernate
            // System
            property bool roman: true
            // Notices. Silence (also set by guards): normal notifications are not shown, critical ones always are
            property bool dnd: false
            property int noteTime: 6      // s, if the app did not set its own; 0 means wait until dismissed
            property int noteDeck: 5      // how many are visible in the deck
        }
    }

    // kitty: include file with palette colors (kitty.conf includes it), SIGUSR1 rereads the config
    FileView { id: kitty; path: root.dir + "/kitty.conf"; printErrors: false }

    function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }

    // monitors: all outputs from hyprctl, per-monitor config in store.monitors[name] = { w,h,refresh,scale }.
    // w/h 0 means native; scale 0 means auto. Disconnected monitor configs persist and apply when they appear.
    property var mons: []
    property string primaryName: ""
    property bool monWanted: false
    readonly property var mon: effectiveMon(primaryName) // compat: primary monitor view

    function monInfo(name) { return mons.find(m => m.name === name) || null; }
    function monCfg(name) { return ((store.monitors || {})[name]) || null; }
    function resolutions(name) {
        const m = monInfo(name);
        return m ? m.modes.map(x => ({ w: x.w, h: x.h })) : [];
    }
    function ratesFor(name, w, h) {
        const m = monInfo(name);
        const mode = m ? m.modes.find(x => x.w === w && x.h === h) : null;
        return (mode && mode.rates) ? mode.rates : (m && m.rates ? m.rates : [60, 120]);
    }
    function effectiveMon(name) {
        const m = monInfo(name);
        if (!m) return { name: name || "", w: 0, h: 0, scale: 1, rates: [60, 120], refresh: 60, scaleVal: 0 };
        const cfg = monCfg(name) || {};
        const modes = m.modes;
        let w = +cfg.w || 0, h = +cfg.h || 0;
        let mode = modes.find(x => x.w === w && x.h === h);
        if (!mode) { w = m.w; h = m.h; mode = modes.find(x => x.w === w && x.h === h) || { w, h, rates: m.rates }; }
        const rates = mode.rates.length ? mode.rates : m.rates;
        const wantHz = +cfg.refresh || 0;
        const refresh = !rates.length ? 60
            : wantHz > 0 ? rates.reduce((a, b) => Math.abs(b - wantHz) < Math.abs(a - wantHz) ? b : a, rates[0])
            : rates[rates.length - 1]; // no explicit config: keep highest/native, don't degrade
        const scaleVal = +cfg.scale || 0;
        return { name, w, h, scale: scaleVal || m.scale || 1, rates, refresh, scaleVal };
    }
    function writeMon(name, patch) {
        const all = Object.assign({}, store.monitors || {});
        const cur = Object.assign({ w: 0, h: 0, refresh: 120, scale: 0 }, all[name] || {});
        all[name] = Object.assign(cur, patch);
        store.monitors = all;
    }

    Process {
        id: monProc
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let all = [];
                try { all = JSON.parse(text); } catch (e) { return; }
                const mons = all.map(m => {
                    const modes = m.availableModes.map(s => /(\d+)x(\d+)@([\d.]+)/.exec(s)).filter(Boolean).map(r => [+r[1], +r[2], Math.round(+r[3])]);
                    const [w, h] = modes.reduce((a, b) => b[0] * b[1] > a[0] * a[1] ? b : a, [m.width, m.height]);
                    const byRes = {};
                    for (const [mw, mh, hz] of modes) {
                        const k = mw + "x" + mh;
                        if (!byRes[k]) byRes[k] = { w: mw, h: mh, rates: [] };
                        byRes[k].rates.push(hz);
                    }
                    const resModes = Object.values(byRes).map(x => ({ w: x.w, h: x.h, rates: [...new Set(x.rates)].sort((a, b) => a - b) }))
                        .sort((a, b) => (b.w * b.h - a.w * a.h) || (b.w - a.w));
                    const rates = [...new Set(modes.filter(r => r[0] === w && r[1] === h).map(r => r[2]))].sort((a, b) => a - b);
                    return { name: m.name, w, h, x: m.x, y: m.y, scale: m.scale, rates: rates.length ? rates : [Math.round(m.refreshRate)], modes: resModes.length ? resModes : [{ w, h, rates: rates.length ? rates : [Math.round(m.refreshRate)] }] };
                });
                root.mons = mons;
                const primary = mons.find(x => x.name.startsWith("eDP")) || mons[0];
                root.primaryName = primary ? primary.name : "";
                root.seedLegacy();
                if (root.monWanted) { root.monWanted = false; root.applyMonitors(); }
                else root.applySaved();
            }
        }
    }
    function seedLegacy() {
        if (!primaryName) return;
        const has = store.monitors && Object.keys(store.monitors).length > 0;
        if (has) return;
        if (!store.monScale && !store.refresh) return;
        writeMon(primaryName, { w: 0, h: 0, refresh: store.refresh || 120, scale: store.monScale || 0 });
    }
    function applySaved() {
        for (const m of mons) if (monCfg(m.name)) monitor(m.name);
    }
    function applyMonitors() {
        if (!mons.length) { monWanted = true; return; }
        for (const m of mons) if (monCfg(m.name)) monitor(m.name); // don't force unconfigured monitors
    }

    // auto: hypr chooses the scale; the resulting one is learned by rereading the monitors
    Timer { id: monReread; interval: 500; onTriggered: monProc.running = true }
    function monitor(name) {
        const target = name || primaryName;
        const info = monInfo(target);
        if (!info) { if (!name) monWanted = true; return; }
        const e = effectiveMon(target);
        const scale = e.scaleVal || '"auto"';
        const pos = (info.x === undefined || info.y === undefined) ? "auto" : (info.x + "x" + info.y);
        hypr(`hl.monitor({ output = "${target}", mode = "${e.w}x${e.h}@${e.refresh}", position = "${pos}", scale = ${scale} })`);
        monReread.restart();
    }
    readonly property var scales: ["auto", "1", "1.25", "1.5", "2"]
    // compat: primary monitor
    readonly property var rates: effectiveMon(primaryName).rates
    readonly property int refreshHz: effectiveMon(primaryName).refresh
    readonly property real scale: effectiveMon(primaryName).scale
    readonly property int scaleIdx: { const v = effectiveMon(primaryName).scaleVal; return v ? scales.indexOf(String(v)) : 0; }
    function setScale(i) { if (primaryName) setMonScale(primaryName, i); }
    function setMonScale(name, i) { writeMon(name, { scale: i ? +scales[i] : 0 }); monitor(name); }
    function setMonMode(name, w, h, hz) { writeMon(name, { w: +w, h: +h, refresh: +hz }); monitor(name); }
    function windows() {
        const s = store;
        hypr(`hl.config({ general = { gaps_in = ${s.gapsIn}, gaps_out = ${s.gapsOut}, border_size = ${s.border} }, `
           + `decoration = { rounding = ${s.rounding}, blur = { enabled = ${blurOn} }, shadow = { enabled = ${shadowOn} } } })`);
    }
    // ponytail: on/off only; slam/snap would override curves from animations.lua
    function motion() { hypr(`hl.config({ animations = { enabled = ${moving} } })`); }
    readonly property var switches: [["alt+shift", "grp:alt_shift_toggle"], ["caps", "grp:caps_toggle"], ["ctrl+shift", "grp:ctrl_shift_toggle"]]
    function input() {
        const s = store;
        hypr(`hl.config({ input = { kb_options = "${switches[s.kbSwitch]?.[1] ?? switches[0][1]}", repeat_delay = ${s.repeatDelay}, repeat_rate = ${s.repeatRate}, `
           + `sensitivity = ${s.sens / 100}, accel_profile = "${s.flat ? "flat" : "adaptive"}", touchpad = { natural_scroll = ${s.natural}, `
           + `tap_to_click = ${s.tap}, disable_while_typing = ${s.typingOff}, scroll_factor = ${s.scroll / 100} } } })`);
    }
    // hibernation is not available everywhere (needs swap for resume, zram is not enough); ask logind. If absent, normal sleep and the hibernation
    // items are hidden. If the response arrives after idle(), rewrite the config (the lock does not call idle(), so it is unaffected)
    property bool canHibernate: false
    property bool idleDone: false
    readonly property bool hibernateOn: store.hibernate && canHibernate
    onCanHibernateChanged: if (idleDone) idle()
    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanSuspendThenHibernate"]
        stdout: StdioCollector { onStreamFinished: root.canHibernate = text.includes('"yes"') }
    }
    // hypridle does not reread its config on the fly: write our own and restart. If the text is the same and hypridle is alive, do nothing,
    // so a shell reload does not reset the idle counter
    function idle() {
        idleDone = true;
        const s = store, dpms = a => `hyprctl dispatch 'hl.dsp.dpms({action = "${a}"})'`;
        const at = (min, on, back) => min ? `\nlistener {\n    timeout = ${min * 60}\n    on-timeout = ${on}${back ? `\n    on-resume = ${back}` : ""}\n}\n` : "";
        const conf = "# demonshot: written by Rules.idle() from rules.json, do not edit by hand\n"
            + "general {\n    lock_cmd = ~/.config/quickshell/rice/rice lock\n"
            + `    before_sleep_cmd = loginctl lock-session\n    after_sleep_cmd = ${dpms("on")}\n}\n`
            + at(s.lockAfter, "loginctl lock-session") + at(s.dpmsAfter, dpms("off"), dpms("on"))
            + at(s.sleepAfter, hibernateOn ? "systemctl suspend-then-hibernate" : "systemctl suspend");
        Quickshell.execDetached(["sh", "-c", 'f="$1/hypridle.conf"; printf %s "$2" | cmp -s - "$f" && pgrep -x hypridle >/dev/null && exit; '
                                       + 'printf %s "$2" > "$f"; pkill -x hypridle; exec hypridle -c "$f"', "sh", dir, conf]);
    }
    function brightness() { Quickshell.execDetached(["brightnessctl", "-q", "set", store.brightness + "%"]); }
    function night() {
        Quickshell.execDetached(["sh", "-c", store.night ? `pkill -x hyprsunset; exec hyprsunset -t ${store.warmth}` : "pkill -x hyprsunset"]);
    }

    // palette: Theme repaints itself (bindings on pal); here is what lives outside the shell
    function paint() {
        const c = pal.c;
        if (store.paintHypr) {
            const h = c.map(x => x.slice(1));
            hypr(`hl.config({ general = { col = { active_border = { colors = { "rgb(${h[5]})", "rgb(${h[4]})", "rgb(${h[5]})" }, angle = 135 }, `
               + `inactive_border = "rgb(${h[2]})" } }, decoration = { shadow = { color = "rgba(${h[5]}20)" } } })`);
        }
        if (store.paintKitty) {
            kitty.setText([
                ["foreground", c[7]], ["background", c[1]], ["cursor", c[7]], ["cursor_text_color", c[1]],
                ["selection_foreground", c[7]], ["selection_background", c[3]], ["url_color", c[4]],
                ["active_border_color", c[5]], ["inactive_border_color", c[2]],
                ["active_tab_foreground", c[7]], ["active_tab_background", c[5]],
                ["inactive_tab_foreground", c[6]], ["inactive_tab_background", c[1]], ["tab_bar_background", c[0]]
            ].map(([k, v]) => `${k} ${v}`).join("\n") + "\n");
            Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
        }
    }

    // power modes, as in caelestia: power-profiles-daemon profile. ultra on top: 60 Hz, no animations, blur or shadows,
    // over own settings without touching them: when leaving, they return. 0 ultra, 1 saver, 2 balanced, 3 performance.
    // Windows (blur, shadows) are applied by the caller: demonshot uses windows(), slowy uses Theme.apply() (windows() would remove its rounding)
    readonly property var modes: [
        { name: "ultra", short: "ULT", what: `power saver · ${rates[0]} hz · still` },
        { name: "saver", short: "ECO", what: "power saver" },
        { name: "balanced", short: "BAL", what: "balanced" },
        { name: "performance", short: "MAX", what: "performance" }
    ]
    readonly property int mode: store.ultra ? 0 : PowerProfiles.profile + 1
    readonly property int modeCount: PowerProfiles.hasPerformanceProfile ? 4 : 3
    function setMode(i) {
        i = Math.max(0, Math.min(modeCount - 1, i));
        const hz0 = hz, moving0 = moving;
        store.ultra = i === 0;
        PowerProfiles.profile = i === 0 ? PowerProfile.PowerSaver : i - 1;
        // monitor only if the refresh rate is really different: reconfiguring the output flashes the screen and resets hover (panels go dark)
        if (hz !== hz0) monitor();
        if (moving !== moving0) motion();
    }
    // what is actually set: ultra overrides settings, the lowest screen refresh rate, otherwise the closest to the selected one
    readonly property int hz: store.ultra ? rates[0] : refreshHz
    readonly property bool moving: store.motion && !store.ultra && !store.game
    readonly property bool blurOn: store.blur && !store.ultra && !store.game
    readonly property bool shadowOn: store.shadow && !store.ultra && !store.game

    // shell startup: everything except brightness (keys and OSD control it; it must not be overwritten on every launch)
    function applyAll() {
        applyMonitors(); windows(); motion(); night(); paint(); input(); idle();
    }
}
