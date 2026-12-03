import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components
import qs.settings
import "../slots.js" as Slots
import "./keybinds.js" as K

// slowy settings: Super+I. Not a form but objects. On the left a column of JetBrains Mono words, as in the power menu: the selection is large, with a red
// dot. On the right the section live: home is a 3 x 3 bento layout, deck is a screen with a panel at the edge, windows is a desktop with gaps,
// idle is a minute scale along which the screen turns off. Numbers are rings of dots (drag around, wheel), toggles are pills,
// where white slides out. Up/down switch sections, Tab moves over objects, left/right change, esc closes.
// Everything takes effect immediately: Theme.state (slowy.json) and Rules.store (rules.json, shared with demonshot) plus the needed apply.
// Gaps/border/blur/shadows via Theme.apply: Rules.windows() would return the demonshot look to windows
PanelWindow {
    id: root

    property int sel: 0
    signal wallRequested // wallpaper is its own screen (wall/Walls), opened by shell.qml
    readonly property var sections: ["HOME", "DECK", "BAR", "LOOK", "WINDOWS", "DISPLAY", "POWER", "INPUT", "DOCKS", "IDLE", "SHELL", "LAUNCHER", "LOGIN", "KEYBIND", "ABOUT"]
    readonly property string moves: "shift ←→ move · ↵ swap · del drop · drag"
    readonly property string rings: "drag round the rings · scroll"
    readonly property var hints: [moves, moves, moves, "", rings, rings, "↵ or click a mode", rings, "", "drag the marks", "", "", "", "click a chord, then press keys · esc cancel · backspace reset", ""]
    // distro shown in ABOUT: read from the file, not hardcoded, so a reinstall keeps it true
    property string distro: ""
    FileView {
        path: "/etc/os-release"
        printErrors: false
        onLoaded: {
            const m = String(text()).match(/PRETTY_NAME="?([^"\n]+)"?/);
            root.distro = m ? m[1] : "unknown";
        }
    }
    // kernel runs beside the distro in ABOUT: uname -r, asked for when the section opens
    property string kernel: ""
    Process {
        id: uname
        stdout: StdioCollector { onStreamFinished: root.kernel = text.trim() }
    }
    readonly property var r: Rules.store

    // glyphs for home views, deck sections and the bar tray
    readonly property var icons: ({
        weather: "\u{F0595}", focus: "\u{F0150}", cpu: "\u{F061A}", ram: "\u{F035B}", gpu: "\u{F08AE}", disk: "\u{F02CA}",
        battery: "\u{F0079}", player: "\u{F040A}", system: "\u{F0128}", cat: "\u{F011B}", cava: "\u{F0EA2}",
        clock: "\u{F0150}", perf: "\u{F04C5}", net: "\u{F05A9}", media: "\u{F075A}",
        layout: "\u{F030C}", pkg: "\u{F03D7}", wifi: "\u{F05A9}", bluetooth: "\u{F00AF}", sound: "\u{F057E}", notes: "\u{F009A}",
        mode: "\u{F04C5}", power: "\u{F0425}"
    })
    // round home widgets, the rest are 40 squares. ponytail: ram/gpu/disk/battery is a guess (rings); Home will decide, then adjust
    readonly property var rounds: ["weather", "cpu", "ram", "gpu", "disk", "battery", "cava"]
    readonly property real rs: Math.max(0.75, Math.min(1.25, (screen?.width ?? 1920) / 1920))
    readonly property real rhs: Math.max(0.75, Math.min(1.25, (screen?.height ?? 1080) / 1080))

    // ---- opening: its own animation (slowy layers have no_anim in hypr). The section is remembered between openings ----
    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    function open() {
        const name = Hyprland.focusedMonitor?.name;
        const i = Quickshell.screens.findIndex(s => s.name === name);
        if (i >= 0) disp.monIdx = i;
        shown = true;
        stage.forceActiveFocus();
    }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    function go(i) {
        sel = (i + sections.length) % sections.length;
        stage.forceActiveFocus(); // focus in a hidden section would be lost
    }

    // ---- id lists in Theme.state: home widgets, deck sections, bar tray. We edit a copy; JsonAdapter writes the file on assignment.
    // All return a new cursor ----
    function edit(key, f) {
        const a = Theme.state[key].slice();
        f(a);
        Theme.state[key] = a;
    }
    // one write updates both keys: slots hold the position, widgets the ordered ids
    function applySlots(s) {
        Theme.state.widgetSlots = s;
        Theme.state.widgets = Slots.syncWidgets(s, Theme.state.widgets);
    }
    function move(key, i, to) {
        if (to < 0 || to >= Theme.state[key].length || to === i) return i;
        if (key === "widgets") {
            const a = Theme.state.widgets, s = Slots.swap(Theme.state.widgetSlots, Theme.kinds, a[i], a[to]);
            if (s) applySlots(s);
            else edit(key, b => b.splice(to, 0, b.splice(i, 1)[0]));
            return to;
        }
        edit(key, a => a.splice(to, 0, a.splice(i, 1)[0]));
        return to;
    }
    function cut(key, i) {
        const n = Theme.state[key].length;
        if (i >= n) return i;
        const id = key === "widgets" ? Theme.state.widgets[i] : null;
        edit(key, a => a.splice(i, 1));
        if (id) applySlots(Slots.clear(Theme.state.widgetSlots, id));
        return Math.max(0, Math.min(i, n - 2));
    }
    // Enter on the selection: the next one from all that is not present yet. In an empty list, the first free one
    function cycle(key, i, all) {
        const a = Theme.state[key];
        if (all.every(k => a.includes(k))) return i;
        i = Math.min(i, a.length);
        let j = all.indexOf(a[i]);
        do j = (j + 1) % all.length; while (a.includes(all[j]));
        const old = a[i], next = all[j];
        edit(key, b => b[i] = next);
        if (key === "widgets") {
            let s = Slots.clear(Theme.state.widgetSlots, old);
            const cell = Slots.firstFit(s, Theme.kinds, next);
            if (cell >= 0) s = Slots.place(s, Theme.kinds, next, cell) ?? s;
            applySlots(s);
            return Theme.state.widgets.indexOf(next);
        }
        return i;
    }
    // tray: if present, remove; if not, place after the selection
    function flip(key, w, cur) {
        const a = Theme.state[key], i = a.indexOf(w);
        if (i >= 0) {
            edit(key, b => b.splice(i, 1));
            if (key === "widgets") applySlots(Slots.clear(Theme.state.widgetSlots, w));
            return Math.max(0, Math.min(i < cur ? cur - 1 : cur, a.length - 2));
        }
        const at = Math.min(cur + 1, a.length);
        edit(key, b => b.splice(at, 0, w));
        if (key === "widgets") {
            const cell = Slots.firstFit(Theme.state.widgetSlots, Theme.kinds, w);
            if (cell >= 0) {
                const s = Slots.place(Theme.state.widgetSlots, Theme.kinds, w, cell);
                if (s) applySlots(s);
            }
            return Theme.state.widgets.indexOf(w);
        }
        return at;
    }
    // list keys while focused: left/right select, shift left/right reorder, Enter/space change view, del remove. -1 means the key is not ours
    function nav(e, key, cur, all) {
        const n = Theme.state[key].length, d = e.key === Qt.Key_Left ? -1 : e.key === Qt.Key_Right ? 1 : 0;
        if (d && (e.modifiers & Qt.ShiftModifier)) return move(key, cur, cur + d);
        if (d) return n ? (cur + d + n) % n : 0;
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) return cycle(key, cur, all);
        if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) return cut(key, cur);
        return -1;
    }
    SystemClock { id: clock; enabled: root.visible; precision: SystemClock.Minutes }
    readonly property string hello: { const h = clock.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
    readonly property string who: (Theme.state.name || Quickshell.env("USER")).replace(/&/g, "&amp;").replace(/</g, "&lt;")

    // name and label of the current shell from its rice.json (the same one the Rice app renders)
    property var meta: ({})
    FileView { path: Quickshell.shellPath("rice.json"); onLoaded: try { root.meta = JSON.parse(text()); } catch (e) {} }
    // "switch shell" only when there is something to choose from: other shells, folders with rice.json nearby (Demon's Shot...)
    property int shells: 1
    Process {
        running: root.visible
        command: [Quickshell.env("HOME") + "/.config/quickshell/rice/rice", "list"]
        stdout: StdioCollector { onStreamFinished: root.shells = text.trim().split("\n").length }
    }

    // ---- login: which display manager comes up before the desktop. The helper runs through pkexec and only writes system
    // state; the switch takes effect on reboot or logout, never by restarting the display manager inside a session ----
    property string login: "default"
    property bool loginReady: false
    property bool loginBusy: false
    property string loginError: ""
    readonly property string loginHelper: Quickshell.shellPath("login")
    function refreshLogin() {
        loginStatus.running = true;
        loginCheck.running = true;
    }
    function setLogin(target) {
        if (target === root.login || root.loginBusy) return;
        if (target === "slowy" && !root.loginReady) {
            root.loginError = "sddm or the slowy theme is missing";
            return;
        }
        root.loginError = "";
        root.loginBusy = true;
        loginApply.target = target;
        loginApply.running = true;
    }
    Process {
        id: loginStatus
        command: ["/bin/sh", root.loginHelper, "status"]
        stdout: StdioCollector { onStreamFinished: root.login = text.trim() || "default" }
    }
    Process {
        id: loginCheck
        command: ["/bin/sh", root.loginHelper, "check"]
        stdout: StdioCollector { onStreamFinished: { const t = text.trim(); root.loginError = t === "ready" ? "" : "missing: " + t; } }
        onExited: code => root.loginReady = code === 0
    }
    Process {
        id: loginApply
        property string target: ""
        command: ["/usr/bin/pkexec", root.loginHelper, "apply", target]
        stderr: StdioCollector { onStreamFinished: root.loginError = text.trim() }
        onExited: code => {
            root.loginBusy = false;
            if (code === 0) root.loginError = "";
            else if (!root.loginError) root.loginError = "cancelled or failed; nothing changed";
            root.refreshLogin();
        }
    }
    onVisibleChanged: if (visible) root.refreshLogin()

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "slowy-prefs"

    Rectangle {
        anchors.fill: parent
        color: Theme.bg // solid: bright pieces of windows behind showed through at 5%
        opacity: root.t
        MouseArea { anchors.fill: parent; onClicked: stage.forceActiveFocus() } // outside click only clears focus; esc closes
    }

    Stage {
        id: stage
        opacity: root.t
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Up || e.key === Qt.Key_K) root.go(root.sel - 1);
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) root.go(root.sel + 1);
            else if (e.key === Qt.Key_Right && stage.activeFocus) stage.nextItemInFocusChain(true)?.forceActiveFocus();
            else if (e.key === Qt.Key_Escape) root.close();
            else return;
            e.accepted = true;
        }

        // sections: the selected one is large with a red dot (while the name is being typed the red is the caret and the dot turns white)
        Column {
            id: sectionList
            x: 150 - 30 * (1 - root.t)
            anchors.verticalCenter: parent.verticalCenter
            // centered in the space above the hint strip, so the large selected word never slides under it
            anchors.verticalCenterOffset: -hintBar.height / 2
            // the list grows with every section: shrink it when it would run off the top or under the strip
            scale: Math.min(1, (stage.height - hintBar.height - 24) / Math.max(1, childrenRect.height))
            spacing: 22
            Repeater {
                model: root.sections
                Row {
                    id: word
                    required property string modelData
                    required property int index
                    readonly property bool on: root.sel === index
                    spacing: 26
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: word.on
                        width: 26
                        height: 26
                        radius: 13
                        color: name.activeFocus ? Theme.fg : Theme.red
                    }
                    Num {
                        text: word.modelData
                        font.family: Theme.nf
                        font.pixelSize: word.on ? 112 : 46
                        color: word.on ? Theme.fg : Theme.mute
                        Behavior on font.pixelSize { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                        Behavior on color { ColorAnimation { duration: Theme.t } }
                    }
                    TapHandler { onTapped: root.go(word.index) }
                }
            }
        }

        Rectangle {
            id: hintBar
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Math.max(64, 80 * root.rhs)
            color: Theme.bg
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Theme.s2 }
            Row {
                x: Math.max(40, 150 * root.rs)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.max(36, 80 * root.rs)
                Lb { text: "↑↓ section"; px: 11 }
                Lb { text: "tab · ←→ change"; px: 11 }
                Lb { visible: !!text; text: root.hints[root.sel]; px: 11 }
                Lb { text: "esc close"; px: 11; TapHandler { onTapped: root.close() } }
            }
        }

        // ---- HOME: home at 168/220 scale, with the same views. Positions come from widgetSlots; click to select, another click or Enter
        // for the next view, drag into a cell to place it. What does not fit in 3 x 3 is on the right as a pale outline ----
        Page {
            id: home
            k: 0
            caption: `home · bento 3 × 3 · ${used} of 9 cells`
            readonly property var cells: Theme.state.widgets.map((id, i) => {
                const a = (Theme.state.widgetSlots ?? []).indexOf(id);
                return { id, i, row: a >= 0 ? Math.floor(a / 3) : 0, col: a >= 0 ? a % 3 : 0,
                         span: Theme.kinds[id] ?? 1, fits: a >= 0 };
            });
            readonly property var placed: cells.filter(c => c.fits)
            readonly property var off: cells.filter(c => !c.fits)
            readonly property int used: placed.reduce((a, c) => a + c.span, 0)
            readonly property var cur_: cells[cur] ?? null
            property int cur: 0

            function tap(i) {
                grid.forceActiveFocus();
                cur = cur === i ? root.cycle("widgets", i, Object.keys(Theme.kinds)) : i;
            }
            // dropped at grid point p: the widget lands in that cell, swapping with the occupant when both fit. Outside the grid nothing happens
            function drop(id, p) {
                if (p.x < 0 || p.y < 0 || p.x > grid.width || p.y > grid.height) return;
                const at = Math.min(2, Math.floor(p.y / 184)) * 3 + Math.min(2, Math.floor(p.x / 184));
                const s = Slots.place(Theme.state.widgetSlots, Theme.kinds, id, at);
                if (!s) return;
                if (!Theme.state.widgets.includes(id)) Theme.state.widgets = Theme.state.widgets.concat([id]);
                applySlots(s);
                cur = Theme.state.widgets.indexOf(id);
            }

            Flow {
                width: parent.width
                spacing: 60

                BentoCard {
                    title: "layout"
                    span: 2
                    Item {
                        id: grid
                        width: Math.min(536, parent.width)
                        height: width
                        activeFocusOnTab: true
                        Keys.onPressed: e => {
                            const c = root.nav(e, "widgets", home.cur, Object.keys(Theme.kinds));
                            if (c < 0) return;
                            home.cur = c;
                            e.accepted = true;
                        }
                        Repeater {
                            model: 9
                            Dots {
                                required property int index
                                x: index % 3 * (grid.width / 3)
                                y: Math.floor(index / 3) * (grid.width / 3)
                            }
                        }
                        Repeater {
                            model: home.placed
                            Tile {
                                cell: grid.width / 3 - 16
                                gap: 16
                                x: modelData.col * (grid.width / 3)
                                y: modelData.row * (grid.width / 3)
                            }
                        }
                    }
                }

                BentoCard {
                    title: "cells"
                    Num { id: usedN; text: home.used; font.pixelSize: 96 }
                    Lb { width: parent.width; elide: Text.ElideRight; text: !home.cur_ ? "empty · ↵ adds one" : `${home.cur_.id} · ${home.cur_.span} cell${home.cur_.span > 1 ? "s" : ""}${home.cur_.fits ? "" : " · off grid"}` }
                    Lb { text: home.off.length ? `off grid · ${home.off.length}` : "everything fits" }
                    Flow {
                        width: parent.width
                        spacing: 10
                        Repeater {
                            model: home.off
                            Tile { cell: 84; gap: 8 }
                        }
                    }
                }
            }

            Tray {
                id: homeTray
                ids: Object.keys(Theme.kinds)
                icons: root.icons
                used: Theme.state.widgets
                dim: home.off.map(c => c.id)
                widths: Theme.kinds
                onToggled: key => home.cur = root.flip("widgets", key, home.cur)
                onDropped: (key, x, y) => home.drop(key, grid.mapFromItem(homeTray, x, y))
            }
        }

        // ---- DECK: screen, deck at the bottom center, quick settings on the right; both slide out on hovering over their edge.
        // deck sections in order, as in the panel; the tray shows what exists ----
        Page {
            id: deck
            k: 1
            caption: `deck · ${Theme.state.deck.length} of ${Theme.decks.length} sections · bottom edge`
            property int cur: 0
            // section from is dragged (-1 means none): dx is the cursor shift in design px, at is its place in the strip, to is where it will land
            property int from: -1
            property real dx: 0
            readonly property real at: Math.max(10, Math.min(10 + (Theme.state.deck.length - 1) * 104, 10 + from * 104 + dx))
            readonly property int to: Math.round((at - 10) / 104)

            Flow {
                width: parent.width
                spacing: 40

                Mini {
                    // edges that catch the cursor: deck at the bottom, quick settings on the right
                    Seg {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                        width: 320
                        height: 4
                        n: 24
                        f: Theme.state.deckHover ? 1 : 0
                    }
                    Seg {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        width: 4
                        height: 240
                        n: 16
                        vertical: true
                        f: Theme.state.quickHover ? 1 : 0
                    }

                    Rectangle {
                        id: strip
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
                        width: Math.max(1, Theme.state.deck.length) * 104 + 20
                        height: 116
                        radius: 40
                        color: Theme.s1
                        border { width: 1; color: strip.activeFocus ? Theme.fg : Theme.s2 }
                        Behavior on width { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                        activeFocusOnTab: true
                        Keys.onPressed: e => {
                            const c = root.nav(e, "deck", deck.cur, Theme.decks);
                            if (c < 0) return;
                            deck.cur = c;
                            e.accepted = true;
                        }

                        Lb { visible: !Theme.state.deck.length; anchors.centerIn: parent; text: "empty" }
                        Repeater {
                            model: Theme.state.deck
                            Item {
                                id: ds
                                required property string modelData
                                required property int index
                                readonly property bool on: deck.cur === index
                                readonly property bool hot: on && strip.activeFocus
                                // while dragging: this one follows the cursor, those between it and the drop place move one step toward its place
                                readonly property int slot: deck.from < 0 ? index
                                    : index > deck.from && index <= deck.to ? index - 1
                                    : index < deck.from && index >= deck.to ? index + 1 : index
                                x: dd.active ? deck.at : 10 + slot * 104
                                width: 104
                                height: strip.height
                                z: dd.active ? 1 : 0
                                Behavior on x {
                                    enabled: !dd.active
                                    NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 10
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 56
                                        height: 56
                                        radius: 28
                                        color: ds.hot ? Theme.fg : Theme.s2
                                        border { width: ds.on && !ds.hot ? 1 : 0; color: Theme.fg }
                                        Icon { anchors.centerIn: parent; text: root.icons[ds.modelData] ?? ""; font.pixelSize: 24; color: ds.hot ? Theme.ink : Theme.fg }
                                    }
                                    Lb { anchors.horizontalCenter: parent.horizontalCenter; text: ds.modelData; px: 10; color: ds.on ? Theme.fg : Theme.grey }
                                }
                                TapHandler {
                                    onTapped: {
                                        strip.forceActiveFocus();
                                        deck.cur = deck.cur === ds.index ? root.cycle("deck", ds.index, Theme.decks) : ds.index;
                                    }
                                }
                                DragHandler {
                                    id: dd
                                    target: null
                                    yAxis.enabled: false
                                    // without target the shift is in scene px, while Stage is scaled
                                    onActiveTranslationChanged: deck.dx = activeTranslation.x / Theme.s
                                    onActiveChanged: {
                                        if (active) {
                                            deck.cur = ds.index;
                                            deck.from = ds.index;
                                            return;
                                        }
                                        // the drop happens after the signal: a list change recreates the sections, including this one
                                        const from = deck.from, to = deck.to;
                                        Qt.callLater(() => {
                                            deck.from = -1;
                                            deck.cur = root.move("deck", from, to);
                                        });
                                    }
                                }
                            }
                        }
                    }
                }

                Column {
                    spacing: 14
                    Toggle { width: 200; text: "deck · hover"; on: Theme.state.deckHover; onFlip: Theme.state.deckHover = !Theme.state.deckHover }
                    Toggle { width: 200; text: "quick · hover"; on: Theme.state.quickHover; onFlip: Theme.state.quickHover = !Theme.state.quickHover }
                    Lb { topPadding: 6; text: "bottom edge · right edge"; px: 10 }
                }
            }

            Tray {
                ids: Theme.decks
                icons: root.icons
                used: Theme.state.deck
                onToggled: key => deck.cur = root.flip("deck", key, deck.cur)
            }
        }

        // ---- BAR: bar tray as a column, as in the bar, in order from top to bottom; labels on the side. The tray shows what exists ----
        Page {
            id: bar
            k: 2
            caption: `bar · ${Theme.state.bar.length} of ${Theme.bars.length} in the tray · left edge`
            property int cur: 0
            // from is dragged (-1 means none): dy is the cursor shift in design px, at is its place in the column, to is where it will land
            property int from: -1
            property real dy: 0
            readonly property real at: Math.max(10, Math.min(10 + (Theme.state.bar.length - 1) * 68, 10 + from * 68 + dy))
            readonly property int to: Math.round((at - 10) / 68)

            Row {
                spacing: 200

                Rectangle {
                    id: col
                    width: 88
                    height: Math.max(1, Theme.state.bar.length) * 68 + 20
                    radius: 44
                    color: Theme.s1
                    border { width: 1; color: col.activeFocus ? Theme.fg : Theme.s2 }
                    Behavior on height { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                    activeFocusOnTab: true
                    Keys.onPressed: e => {
                        const c = root.nav(e, "bar", bar.cur, Theme.bars);
                        if (c < 0) return;
                        bar.cur = c;
                        e.accepted = true;
                    }

                    Lb { visible: !Theme.state.bar.length; anchors.centerIn: parent; text: "empty"; px: 10 }
                    Repeater {
                        model: Theme.state.bar
                        Item {
                            id: bs
                            required property string modelData
                            required property int index
                            readonly property bool on: bar.cur === index
                            readonly property bool hot: on && col.activeFocus
                            readonly property int slot: bar.from < 0 ? index
                                : index > bar.from && index <= bar.to ? index - 1
                                : index < bar.from && index >= bar.to ? index + 1 : index
                            y: bd.active ? bar.at : 10 + slot * 68
                            width: col.width
                            height: 68
                            z: bd.active ? 1 : 0
                            Behavior on y {
                                enabled: !bd.active
                                NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 52
                                height: 52
                                radius: 26
                                color: bs.hot ? Theme.fg : Theme.s2
                                border { width: bs.on && !bs.hot ? 1 : 0; color: Theme.fg }
                                Icon { anchors.centerIn: parent; text: root.icons[bs.modelData] ?? ""; font.pixelSize: 22; color: bs.hot ? Theme.ink : Theme.fg }
                            }
                            Lb { x: parent.width + 24; anchors.verticalCenter: parent.verticalCenter; text: bs.modelData; px: 10; color: bs.on ? Theme.fg : Theme.grey }
                            TapHandler {
                                onTapped: {
                                    col.forceActiveFocus();
                                    bar.cur = bar.cur === bs.index ? root.cycle("bar", bs.index, Theme.bars) : bs.index;
                                }
                            }
                            DragHandler {
                                id: bd
                                target: null
                                xAxis.enabled: false
                                onActiveTranslationChanged: bar.dy = activeTranslation.y / Theme.s
                                onActiveChanged: {
                                    if (active) {
                                        bar.cur = bs.index;
                                        bar.from = bs.index;
                                        return;
                                    }
                                    const from = bar.from, to = bar.to;
                                    Qt.callLater(() => {
                                        bar.from = -1;
                                        bar.cur = root.move("bar", from, to);
                                    });
                                }
                            }
                        }
                    }
                }

                Column {
                    spacing: 14
                    Pick {
                        label: "style"
                        opts: ["slowy", "vdx"]
                        cur: Math.max(0, ["slowy", "vdx"].indexOf(Theme.state.barStyle))
                        onPicked: i => Theme.state.barStyle = ["slowy", "vdx"][i]
                    }
                    Pick {
                        visible: Theme.state.barStyle === "slowy"
                        label: "orient"
                        opts: ["horizontal", "vertical"]
                        cur: Math.max(0, ["horizontal", "vertical"].indexOf(Theme.state.barOrient))
                        onPicked: i => Theme.state.barOrient = ["horizontal", "vertical"][i]
                    }
                    Pick {
                        visible: Theme.state.barStyle === "vdx" || Theme.state.barOrient === "horizontal"
                        label: "position"
                        opts: ["top", "bottom"]
                        cur: Math.max(0, ["top", "bottom"].indexOf(Theme.state.barY))
                        onPicked: i => Theme.state.barY = ["top", "bottom"][i]
                    }                    FontPick {
                        label: "bar font"
                        opts: Theme.fontNames
                        cur: Math.max(0, Theme.fontNames.indexOf(Theme.state.barFont))
                        onPicked: i => Theme.state.barFont = Theme.fontNames[i]
                    }
                    Pick {
                        label: "ws style"
                        opts: ["circle", "number"]
                        cur: Math.max(0, ["circle", "number"].indexOf(Theme.state.barWs))
                        onPicked: i => Theme.state.barWs = ["circle", "number"][i]
                    }
                    Toggle { width: 180; text: "ws preview"; on: Theme.state.barWsPreview; onFlip: Theme.state.barWsPreview = !Theme.state.barWsPreview }
                    Pick {
                        visible: Theme.state.barStyle === "vdx"
                        label: "pill height"
                        opts: ["32", "36", "40"]
                        cur: Math.max(0, [32, 36, 40].indexOf(Theme.state.pillHeight))
                        onPicked: i => Theme.state.pillHeight = [32, 36, 40][i]
                    }
                    Pick {
                        visible: Theme.state.barStyle === "vdx"
                        label: "top gap"
                        opts: ["0", "8", "16", "24"]
                        cur: Math.max(0, [0, 8, 16, 24].indexOf(Theme.state.topGap))
                        onPicked: i => Theme.state.topGap = [0, 8, 16, 24][i]
                    }
                    Lb { visible: Theme.state.barStyle === "vdx"; topPadding: 6; text: "vdx island"; px: 10 }
                    Pick {
                        visible: Theme.state.barStyle === "vdx"
                        label: "icon size"
                        opts: ["small", "medium", "large"]
                        cur: Math.max(0, [0, 2, 4].indexOf(Theme.state.barIconGrow))
                        onPicked: i => Theme.state.barIconGrow = [0, 2, 4][i]
                    }
                    Pick {
                        visible: Theme.state.barStyle === "vdx"
                        label: "hub width"
                        opts: ["360", "400", "440"]
                        cur: Math.max(0, [360, 400, 440].indexOf(Theme.state.hubWidth))
                        onPicked: i => Theme.state.hubWidth = [360, 400, 440][i]
                    }
                    Toggle {
                        visible: Theme.state.barStyle === "vdx"
                        width: 200; text: "show clock"; on: Theme.state.showClock
                        onFlip: Theme.state.showClock = !Theme.state.showClock
                    }
                    Toggle {
                        visible: Theme.state.barStyle === "vdx"
                        width: 200; text: "notice dot"; on: Theme.state.noticeDot
                        onFlip: Theme.state.noticeDot = !Theme.state.noticeDot
                    }
                    Toggle {
                        visible: Theme.state.barStyle === "vdx"
                        width: 200; text: "hub player"; on: Theme.state.hubPlayer
                        onFlip: Theme.state.hubPlayer = !Theme.state.hubPlayer
                    }
                    Toggle { width: 200; text: "window title"; on: Theme.state.barTitle; onFlip: Theme.state.barTitle = !Theme.state.barTitle }
                    Lb { topPadding: 6; text: "above the clock"; px: 10 }
                }
            }

            Tray {
                ids: Theme.bars
                icons: root.icons
                used: Theme.state.bar
                onToggled: key => bar.cur = root.flip("bar", key, bar.cur)
            }
        }

        // ---- LOOK: home in miniature follows the toggles; the name goes into a pill ----
        Page {
            id: look
            k: 3
            caption: "look · the home screen, live"
            property bool dim: false // colon is dimmed
            Timer { running: look.visible && root.visible && Theme.state.blink; interval: 500; repeat: true; onTriggered: look.dim = !look.dim }

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "preview"
                    span: 2
                    Mini {
                        width: Math.min(760, parent.width)
                        Row {
                            visible: Theme.state.showHomeClock
                            x: 60
                            y: 52
                            Num { id: hrs; text: Theme.hh(clock.date); font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize * 0.4 }
                            Num { text: ":"; font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize * 0.4; opacity: Theme.state.blink && look.dim ? 0.2 : 1 }
                            Num { text: Qt.formatTime(clock.date, "mm"); font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize * 0.4 }
                            Lb { visible: !Theme.state.clock24; anchors.baseline: hrs.baseline; leftPadding: 12; text: clock.date.getHours() < 12 ? "am" : "pm" }
                        }
                        Lb { visible: Theme.state.showHomeMeta; x: 64; y: 172 + parent.textDrop; text: Qt.locale("en_US").toString(clock.date, "dddd · d MMMM"); px: 11; font.family: Theme.state.metaFont }
                        Text {
                            visible: Theme.state.showHomeGreet
                            x: 62
                            y: (Theme.state.showHomeMeta ? 232 : 172) + parent.textDrop
                            textFormat: Text.StyledText
                            text: `${root.hello},<br><font color="${Theme.grey}">${root.who}.</font>`
                            font { family: Theme.state.greetFont; pixelSize: 30; weight: Font.Light }
                            lineHeight: 1.1
                            color: Theme.fg
                        }
                        Lb { visible: Theme.state.showHomeMeta; x: 64; y: (Theme.state.showHomeGreet ? 300 : 220) + parent.textDrop; text: "0 notifications"; px: 9; font.family: Theme.state.metaFont }
                        Seg { visible: Theme.state.edges; x: parent.width - 12; y: 140; width: 4; height: 200; n: 12; f: 0.6; vertical: true }
                        Seg { visible: Theme.state.edges; x: 230; y: parent.height - 10; width: 300; height: 4; n: 24; f: 0.4 }
                    }
                }

                BentoCard {
                    title: "scheme"
                    span: 2 // five pills × 140 seg overflow the half card; full width keeps Pick uncut at any option count
                    Pick {
                        label: ""
                        opts: Theme.schemeNames.map(n => Theme.schemeDisplayNames[n] ?? n)
                        cur: Math.max(0, Theme.schemeNames.indexOf(Theme.state.scheme))
                        onPicked: i => { Theme.state.scheme = Theme.schemeNames[i]; Theme.apply() }
                    }
                }

                BentoCard {
                    title: "wallpaper"
                    Act {
                        icon: "\u{F02E9}"
                        text: "wallpaper"
                        onHit: { root.close(); root.wallRequested(); }
                    }
                }

                BentoCard {
                    title: "home elements"
                    span: 2
                    Toggle { width: 180; text: "24 hours"; on: Theme.state.clock24; onFlip: Theme.state.clock24 = !Theme.state.clock24 }
                    Toggle { width: 180; text: "blink"; on: Theme.state.blink; onFlip: Theme.state.blink = !Theme.state.blink }
                    Toggle { width: 180; text: "edges"; on: Theme.state.edges; onFlip: Theme.state.edges = !Theme.state.edges }
                    Toggle { width: 180; text: "show clock"; on: Theme.state.showHomeClock; onFlip: Theme.state.showHomeClock = !Theme.state.showHomeClock }
                    Toggle { width: 180; text: "show greet"; on: Theme.state.showHomeGreet; onFlip: Theme.state.showHomeGreet = !Theme.state.showHomeGreet }
                    Toggle { width: 180; text: "show meta"; on: Theme.state.showHomeMeta; onFlip: Theme.state.showHomeMeta = !Theme.state.showHomeMeta }
                }

                BentoCard {
                    title: "fonts & clock"
                    span: 2
                    FontPick { label: "clock"; opts: Theme.fontNames; cur: Math.max(0, Theme.fontNames.indexOf(Theme.state.clockFont)); onPicked: i => Theme.state.clockFont = Theme.fontNames[i] }
                    FontPick { label: "greet"; opts: Theme.fontNames; cur: Math.max(0, Theme.fontNames.indexOf(Theme.state.greetFont)); onPicked: i => Theme.state.greetFont = Theme.fontNames[i] }
                    FontPick { label: "meta"; opts: Theme.fontNames; cur: Math.max(0, Theme.fontNames.indexOf(Theme.state.metaFont)); onPicked: i => Theme.state.metaFont = Theme.fontNames[i] }
                    Dial { label: "clock size"; size: 80; from: 80; to: 520; step: 10; value: Theme.state.clockSize; onMoved: v => Theme.state.clockSize = v }
                }

                BentoCard {
                    title: "greeting name"
                    span: 2
                    Rectangle {
                        width: Math.min(520, parent.width)
                        height: 64
                        radius: 32
                        color: Theme.s2
                        border { width: name.activeFocus ? 1 : 0; color: Theme.fg }
                        Lb { id: nameL; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "name"; color: name.activeFocus ? Theme.fg : Theme.grey }
                        TextInput {
                            id: name
                            anchors { left: nameL.right; leftMargin: 20; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                            text: Theme.state.name
                            maximumLength: 24
                            activeFocusOnTab: true
                            font { family: Theme.ui; pixelSize: 22 }
                            color: Theme.fg
                            selectionColor: Theme.s3
                            clip: true
                            onTextEdited: Theme.state.name = text
                            cursorDelegate: Rectangle {
                                width: 2
                                color: name.activeFocus ? Theme.red : "transparent"
                                Timer { running: name.activeFocus; interval: 500; repeat: true; onTriggered: parent.opacity = 1 - parent.opacity }
                            }
                            Text { visible: !name.text; text: Quickshell.env("USER"); font: name.font; color: Theme.mute }
                            Keys.onPressed: e => {
                                if (e.key === Qt.Key_Up || e.key === Qt.Key_Down) root.go(root.sel + (e.key === Qt.Key_Up ? -1 : 1));
                                else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) stage.forceActiveFocus();
                                else return;
                                e.accepted = true;
                            }
                        }
                    }
                }
            }
        }

        // ---- WINDOWS: desktop with two windows using live ring values. Window animation only if motion is on ----
        Page {
            k: 4
            caption: `windows · hyprland · gaps ${gIn.v} / ${gOut.v} · border ${bord.v} · rounding ${rnd.v}`

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "preview"
                    span: 2
                    Mini {
                        id: desk
                        Repeater {
                            model: 2
                            Rectangle {
                                id: wnd
                                required property int index
                                readonly property real o: gOut.v * desk.k
                                readonly property real l: 78 * desk.k + o
                                readonly property real w: (desk.width - l - o - 2 * gIn.v * desk.k) / 2
                                x: index ? l + w + 2 * gIn.v * desk.k : l
                                y: o
                                width: w
                                height: desk.height - 2 * o
                                radius: rnd.v * desk.k
                                color: Theme.s1
                                border { width: bord.v ? Math.max(1, bord.v * desk.k) : 0; color: index ? Theme.s3 : Theme.fg }
                                Behavior on x { enabled: root.r.motion; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                Behavior on y { enabled: root.r.motion; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                Behavior on width { enabled: root.r.motion; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                Behavior on height { enabled: root.r.motion; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                Column {
                                    x: 20; y: 20; spacing: 9
                                    Lb { text: wnd.index ? "zen" : "kitty"; px: 10; color: wnd.index ? Theme.mute : Theme.grey }
                                    Repeater {
                                        model: [0.7, 0.45, 0.85, 0.3, 0.6, 0.5]
                                        Rectangle { required property real modelData; width: (wnd.width - 40) * modelData; height: 5; radius: 2.5; color: Theme.s3 }
                                    }
                                }
                            }
                        }
                    }
                }

                BentoCard {
                    title: "effects"
                    Toggle { width: 180; text: "blur"; on: root.r.blur; onFlip: { root.r.blur = !root.r.blur; Theme.apply(); } }
                    Toggle { width: 180; text: "shadow"; on: root.r.shadow; onFlip: { root.r.shadow = !root.r.shadow; Theme.apply(); } }
                    Toggle { width: 180; text: "motion"; on: root.r.motion; onFlip: { root.r.motion = !root.r.motion; Rules.motion(); } }
                }

                BentoCard {
                    title: "layout"
                    span: 2
                    Dial { id: gIn; label: "gaps in"; to: 30; value: root.r.gapsIn; onMoved: v => { root.r.gapsIn = v; Theme.apply(); } }
                    Dial { id: gOut; label: "gaps out"; to: 60; value: root.r.gapsOut; onMoved: v => { root.r.gapsOut = v; Theme.apply(); } }
                    Dial { id: bord; label: "border"; to: 6; n: 24; value: root.r.border; onMoved: v => { root.r.border = v; Theme.apply(); } }
                    Dial { id: rnd; label: "rounding"; to: 40; value: Theme.state.rounding; onMoved: v => Theme.state.rounding = v }
                }
            }
        }

        // ---- DISPLAY: per-monitor resolution+scale, brightness/night light global ----
        Page {
            id: disp
            k: 5
            property int monIdx: 0
            readonly property var screen: Quickshell.screens[monIdx]
            readonly property string monName: screen ? screen.name : ""
            readonly property var em: Rules.effectiveMon(monName)
            readonly property var resOpts: Rules.resolutions(monName)
            readonly property int resIdx: Math.max(0, resOpts.findIndex(r => r.w === em.w && r.h === em.h))
            readonly property var hzOpts: Rules.ratesFor(monName, em.w, em.h)
            readonly property int hzIdx: Math.max(0, hzOpts.indexOf(em.refresh))
            readonly property int scaleIdx: { const v = em.scaleVal || 0; return v ? Math.max(0, Rules.scales.indexOf(String(v))) : 0; }
            caption: `display · ${monName.toLowerCase()} · ${em.refresh} hz`

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "monitor"
                    span: 2
                    Pick {
                        label: ""
                        opts: Quickshell.screens.map(s => s.name)
                        cur: disp.monIdx
                        onPicked: i => { disp.monIdx = i }
                    }
                }

                BentoCard {
                    title: "resolution & scale"
                    span: 2
                    Drop { label: "scale"; opts: Rules.scales; cur: disp.scaleIdx; onPicked: i => Rules.setMonScale(disp.monName, i) }
                    Drop {
                        label: "res"
                        opts: disp.resOpts.length ? disp.resOpts.map(r => r.w + "x" + r.h) : ["--"]
                        cur: disp.resIdx
                        onPicked: i => {
                            const r = disp.resOpts[i]; if (!r) return;
                            const hz = Rules.ratesFor(disp.monName, r.w, r.h);
                            const pick = hz.indexOf(disp.em.refresh) >= 0 ? disp.em.refresh : hz[hz.length - 1];
                            Rules.setMonMode(disp.monName, r.w, r.h, pick);
                        }
                    }
                    Drop {
                        label: "hz"
                        opts: disp.hzOpts.length ? disp.hzOpts.map(String) : ["--"]
                        cur: disp.hzIdx
                        onPicked: i => { const hz = disp.hzOpts[i]; if (hz) Rules.setMonMode(disp.monName, disp.em.w, disp.em.h, hz); }
                    }
                }

                BentoCard {
                    title: "brightness"
                    visible: Sys.hasBri
                    span: Sys.hasBri ? 1 : 1
                    Dial { size: 180; n: 48; live: true; label: "level"; value: Math.round(Sys.bri * 100); onMoved: v => Sys.setBri(v / 100) }
                    Pick { label: "step"; opts: ["2.5%", "5%", "10%"]; cur: [40, 20, 10].indexOf(Theme.state.briSteps); onPicked: i => Theme.state.briSteps = [40, 20, 10][i] }
                }

                BentoCard {
                    title: "night light"
                    Toggle { text: "enabled"; on: Sys.night; onFlip: Sys.toggleNight() }
                    Dial { label: "warmth · k"; from: 2500; to: 6500; step: 100; value: root.r.warmth; onMoved: v => { root.r.warmth = v; if (root.r.night) Rules.night(); } }
                }
            }
        }

        // ---- POWER: power modes (Rules.modes): four circles, the ring lights by strength, the selected one is white.
        // ultra is power saver and also 60 Hz, without animations, blur or shadows over the settings ----
        Page {
            k: 6
            caption: `power · ${Rules.modes[Rules.mode].what} · ${Rules.hz} hz`

            Flow {
                width: parent.width
                spacing: 12
                BentoCard {
                    title: "modes"
                    span: 2
                    Flow {
                        width: parent.width
                        spacing: 16
                        Repeater {
                            model: Rules.modes.slice(0, Rules.modeCount)
                            Rectangle {
                                id: pc
                                required property var modelData
                                required property int index
                                readonly property bool on: Rules.mode === index
                                width: 190
                                height: 190
                                radius: 95
                                color: on ? Theme.fg : Theme.s1
                                border { width: activeFocus ? 2 : 1; color: activeFocus || on ? Theme.fg : Theme.s2 }
                                Behavior on color { ColorAnimation { duration: Theme.t } }
                                activeFocusOnTab: true
                                Keys.onPressed: e => {
                                    if (e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter && e.key !== Qt.Key_Space) return;
                                    Rules.setMode(index);
                                    e.accepted = true;
                                }
                                Ring { anchors { fill: parent; margins: 12 } n: 40; dot: 5; f: (pc.index + 1) / 4; on: pc.on ? Theme.ink : Theme.fg; off: pc.on ? Theme.mute : Theme.s3 }
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Num { anchors.horizontalCenter: parent.horizontalCenter; text: pc.modelData.short; font.pixelSize: 44; color: pc.on ? Theme.ink : Theme.fg }
                                    Lb { anchors.horizontalCenter: parent.horizontalCenter; text: pc.modelData.name; color: pc.on ? Theme.ink : Theme.grey }
                                }
                                TapHandler { onTapped: Rules.setMode(pc.index) }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                            }
                        }
                    }
                    Lb { width: parent.width; text: Rules.store.ultra ? `ultra · ${Rules.rates[0]} hz, no motion, no blur, no shadows — your settings come back when you leave` : "cpu profile only · hz, motion and looks stay yours" }
                    Lb { visible: !PowerProfiles.hasPerformanceProfile; width: parent.width; text: "no performance profile on this machine" }
                }
            }
        }

        // ---- INPUT: holding a key gives the first dot immediately, then a delay pause, then rate per second; on live rings ----
        Page {
            id: inp
            k: 7
            caption: "input · keyboard · touchpad"
            property int n: 0 // how many are "typed"; 0 means the key is released
            Timer {
                running: inp.visible && root.visible
                repeat: true
                interval: inp.n === 0 ? 700 : inp.n === 1 ? delay.v : 1000 / rate.v
                onTriggered: inp.n = (inp.n + 1) % 41
            }

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "preview"
                    span: 2
                    Row {
                        spacing: 20
                        Rectangle {
                            width: 90; height: 90; radius: 24
                            color: inp.n ? Theme.fg : Theme.s1
                            border { width: 1; color: Theme.s2 }
                            Num { anchors.centerIn: parent; text: "A"; font.pixelSize: 44; color: inp.n ? Theme.ink : Theme.fg }
                        }
                        Column {
                            width: Math.max(180, parent.width - 110)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Flow {
                                width: parent.width
                                spacing: 4
                                Repeater {
                                    model: 40
                                    Rectangle { required property int index; width: 10; height: 10; radius: 5; color: index < inp.n ? Theme.fg : Theme.s2 }
                                }
                            }
                            Lb { text: `hold a key · first, ${delay.v} ms, then ${rate.v} a second` }
                        }
                    }
                }

                BentoCard {
                    title: "keyboard & pointer"
                    span: 2
                    Dial { id: delay; label: "delay · ms"; from: 150; to: 600; step: 10; value: root.r.repeatDelay; onMoved: v => { root.r.repeatDelay = v; Rules.input(); } }
                    Dial { id: rate; label: "rate · /s"; from: 10; to: 60; value: root.r.repeatRate; onMoved: v => { root.r.repeatRate = v; Rules.input(); } }
                    Dial { label: "scroll · %"; from: 10; to: 100; step: 5; value: root.r.scroll; onMoved: v => { root.r.scroll = v; Rules.input(); } }
                    Dial { label: "pointer"; from: -100; to: 100; step: 5; value: root.r.sens; onMoved: v => { root.r.sens = v; Rules.input(); } }
                }

                BentoCard {
                    title: "touchpad"
                    Toggle { text: "natural scroll"; on: root.r.natural; onFlip: { root.r.natural = !root.r.natural; Rules.input(); } }
                    Toggle { text: "tap to click"; on: root.r.tap; onFlip: { root.r.tap = !root.r.tap; Rules.input(); } }
                    Toggle { text: "off while typing"; on: root.r.typingOff; onFlip: { root.r.typingOff = !root.r.typingOff; Rules.input(); } }
                    Toggle { text: "flat accel"; on: root.r.flat; onFlip: { root.r.flat = !root.r.flat; Rules.input(); } }
                }

                BentoCard {
                    title: "keyboard layout"
                    Pick { label: "layout switch"; opts: Rules.switches.map(s => s[0]); cur: root.r.kbSwitch; onPicked: i => { root.r.kbSwitch = i; Rules.input(); } }
                }
            }
        }

        // ---- DOCKS: home dock strip apps ----
        Page {
            id: dockPage
            k: 8
            caption: "dock · pinned apps"
            property string dockQ: ""
            property string vdxQ: ""

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "dock"
                    span: 2
                    Toggle { width: 180; text: "show dock"; on: Theme.state.showHomeDock; onFlip: Theme.state.showHomeDock = !Theme.state.showHomeDock }
                    Dial { label: "bg opacity"; from: 0; to: 100; step: 1; value: Theme.state.dockBgOpacity ?? 100; onMoved: v => Theme.state.dockBgOpacity = v }
                    Dial { label: "radius"; from: 0; to: 40; step: 1; value: Theme.state.dockRadius ?? 20; onMoved: v => Theme.state.dockRadius = v }
                    Toggle { width: 180; text: "edge line"; on: Theme.state.dockEdge ?? true; onFlip: Theme.state.dockEdge = !(Theme.state.dockEdge ?? true) }
                    Dial { label: "edge width"; from: 1; to: 10; step: 1; value: Theme.state.dockEdgeWidth ?? 1; onMoved: v => Theme.state.dockEdgeWidth = v }
                    Lb { text: "edge = white, follows radius. empty apps = auto."; color: Theme.grey; px: 11 }
                }

                BentoCard {
                    title: "apps"
                    span: 2
                    Rectangle {
                        width: Math.min(360, parent.width)
                        height: 44
                        radius: 22
                        color: Theme.s2
                        border { width: dockSearch.activeFocus ? 1 : 0; color: Theme.fg }
                        Lb { id: dockSearchL; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: dockSearch.activeFocus ? Theme.fg : Theme.grey; px: 11 }
                        TextInput {
                            id: dockSearch
                            anchors { left: dockSearchL.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                            text: dockPage.dockQ
                            font { family: Theme.ui; pixelSize: 16 }
                            color: Theme.fg
                            selectionColor: Theme.s3
                            clip: true
                            onTextEdited: dockPage.dockQ = text
                            Text { visible: !dockSearch.text; text: "app name"; font: dockSearch.font; color: Theme.mute }
                        }
                    }
                    Flickable {
                        width: parent.width
                        height: 320
                        clip: true
                        contentWidth: width
                        contentHeight: dockPickCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        Column {
                            id: dockPickCol
                            width: parent.width
                            spacing: 6
                            Repeater {
                                model: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(dockPage.dockQ.toLowerCase())).slice().sort((a, b) => a.name.localeCompare(b.name))
                                delegate: Toggle {
                                    required property var modelData
                                    width: Math.min(320, dockPickCol.width)
                                    text: modelData.name
                                    on: (Theme.state.dockIds ?? []).includes(modelData.id)
                                    onFlip: {
                                        const ids = (Theme.state.dockIds ?? []).slice();
                                        const i = ids.indexOf(modelData.id);
                                        if (i >= 0) ids.splice(i, 1); else ids.push(modelData.id);
                                        Theme.state.dockIds = ids;
                                    }
                                }
                            }
                        }
                    }
                }

                BentoCard {
                    title: "pinned apps"
                    span: 2
                    Toggle { width: 180; text: "show pinned apps"; on: Theme.state.showPinnedApps ?? true; onFlip: Theme.state.showPinnedApps = !(Theme.state.showPinnedApps ?? true) }
                    Lb { text: "shared between slowy and vdx bars."; color: Theme.grey; px: 11 }
                    Rectangle {
                        width: Math.min(360, parent.width)
                        height: 44
                        radius: 22
                        color: Theme.s2
                        border { width: vdxSearch.activeFocus ? 1 : 0; color: Theme.fg }
                        Lb { id: vdxSearchL; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: vdxSearch.activeFocus ? Theme.fg : Theme.grey; px: 11 }
                        TextInput {
                            id: vdxSearch
                            anchors { left: vdxSearchL.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                            text: dockPage.vdxQ
                            font { family: Theme.ui; pixelSize: 16 }
                            color: Theme.fg
                            selectionColor: Theme.s3
                            clip: true
                            onTextEdited: dockPage.vdxQ = text
                            Text { visible: !vdxSearch.text; text: "app name"; font: vdxSearch.font; color: Theme.mute }
                        }
                    }
                    Flickable {
                        width: parent.width
                        height: 320
                        clip: true
                        contentWidth: width
                        contentHeight: vdxPickCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        Column {
                            id: vdxPickCol
                            width: parent.width
                            spacing: 6
                            Repeater {
                                model: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(dockPage.vdxQ.toLowerCase())).slice().sort((a, b) => a.name.localeCompare(b.name))
                                delegate: Toggle {
                                    required property var modelData
                                    width: Math.min(320, vdxPickCol.width)
                                    text: modelData.name
                                    on: (Theme.state.vdxAppIds ?? []).includes(modelData.id)
                                    onFlip: {
                                        const ids = (Theme.state.vdxAppIds ?? []).slice();
                                        const i = ids.indexOf(modelData.id);
                                        if (i >= 0) ids.splice(i, 1); else ids.push(modelData.id);
                                        Theme.state.vdxAppIds = ids;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- IDLE: minute scale without input. Dots dim on every event: awake to locked to screen off to asleep.
        // Labels are dragged along; beyond 60 is never ----
        Page {
            k: 9
            caption: "idle · minutes without input · hypridle"

            Flow {
                width: parent.width
                spacing: 12

                BentoCard {
                    title: "timeline"
                    span: 2
                    Item {
                        width: parent.width
                        height: 300 * Math.min(1, parent.width / 1000)
                        Item {
                            id: line
                            width: 1000
                            height: 300
                            scale: Math.min(1, parent.width / 1000)
                            transformOrigin: Item.TopLeft
                            readonly property var at: [lk.v, dpms.v, zz.v]

                        Repeater {
                            model: 61
                            Rectangle {
                                required property int index
                                readonly property int lvl: line.at.filter(m => m && m <= index).length
                                x: index * 15 - 4
                                y: 246
                                width: 8
                                height: 8
                                radius: 4
                                color: [Theme.fg, Theme.grey, Theme.mute, Theme.s3][lvl]
                            }
                        }
                        Rectangle { x: 62 * 15 - 7; y: 243; width: 14; height: 14; radius: 7; color: "transparent"; border { width: 1; color: Theme.mute } }
                        Repeater {
                            model: [0, 15, 30, 45, 60]
                            Lb { required property int modelData; x: modelData * 15 - width / 2; y: 272; text: modelData; px: 10 }
                        }
                        Lb { x: 62 * 15 - width / 2; y: 272; text: "never"; px: 10 }

                        Mark { id: lk; row: 0; label: "lock"; value: root.r.lockAfter; onMoved: v => { root.r.lockAfter = v; Rules.idle(); } }
                        Mark { id: dpms; row: 1; label: "screen off"; value: root.r.dpmsAfter; onMoved: v => { root.r.dpmsAfter = v; Rules.idle(); } }
                        Mark { id: zz; row: 2; label: Rules.hibernateOn ? "sleep · hibernate" : "sleep"; value: root.r.sleepAfter; onMoved: v => { root.r.sleepAfter = v; Rules.idle(); } }
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: 16
                        Repeater {
                            model: [["awake", Theme.fg], ["locked", Theme.grey], ["dark", Theme.mute], ["asleep", Theme.s3]]
                            Row {
                                required property var modelData
                                spacing: 8
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: parent.modelData[1] }
                                Lb { text: parent.modelData[0]; px: 10 }
                            }
                        }
                    }
                }

                BentoCard {
                    title: "options"
                    Pick { label: "sleep into"; visible: Rules.canHibernate; opts: ["suspend", "hibernate"]; cur: root.r.hibernate ? 1 : 0; onPicked: i => { root.r.hibernate = i === 1; Rules.idle(); } }
                    Toggle { text: "caffeine"; on: Sys.caffeine; onFlip: Sys.caffeine = !Sys.caffeine }
                }
            }
        }

        // ---- SHELL: rice mark and the current shell name; switching is in the Rice app ----
        Page {
            k: 10
            caption: "shell · quickshell"

            Flow {
                width: parent.width
                spacing: 12
                BentoCard {
                    title: "shell"
                    span: 2
                    Row {
                        spacing: 30
                        Image {
                            width: 180; height: 180
                            source: "../assets/warga_slowy_logo.svg"
                            sourceSize: Qt.size(180, 180)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Lb { text: "running now" }
                            Num { text: root.meta.name ?? "SLOWY"; font.family: "Bebas Neue"; font.weight: Font.Normal; font.variableAxes: ({}); topPadding: 0; bottomPadding: 0; font.pixelSize: 100 }
                            Lb { text: root.meta.tagline ?? "" }
                        }
                    }
                }
                BentoCard {
                    title: "actions"
                    span: 2
                    Act { visible: root.shells > 1; icon: "\u{F04E1}"; text: "switch shell"; onHit: { root.close(); Quickshell.execDetached(["qs", "-c", "rice"]); } }
                    Act { icon: "\u{F0450}"; text: "reload"; onHit: Quickshell.reload(false) }
                    Toggle { text: "do not disturb"; on: Theme.state.dnd; onFlip: Theme.state.dnd = !Theme.state.dnd }
                }
            }
        }

        // ---- LAUNCHER: app launcher style ----
        Page {
            k: 11
            caption: "launcher · style"

            Flow {
                width: parent.width
                spacing: 12
                BentoCard {
                    title: "launcher ui"
                    span: 2
                    Pick {
                        label: "style"
                        opts: ["classic", "visual"]
                        cur: Math.max(0, ["classic", "visual"].indexOf(Theme.state.launcherStyle))
                        onPicked: i => Theme.state.launcherStyle = ["classic", "visual"][i]
                    }
                    Lb { width: parent.width; text: "Super to open launcher · style applies immediately"; color: Theme.grey }
                }
            }
        }

        // ---- LOGIN: display manager before the desktop. Needs the admin password and a reboot or logout ----
        Page {
            k: 12
            caption: "login · before the desktop"

            Flow {
                width: parent.width
                spacing: 12
                BentoCard {
                    title: "display manager"
                    span: 2
                    Row {
                        spacing: 24
                        Image { width: 160; height: 160; source: "../assets/warga_slowy_logo.svg"; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectFit; smooth: true }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Text { text: "display manager"; font { family: "Bebas Neue"; pixelSize: 52 } color: Theme.fg }
                            Pick {
                                label: "dm"
                                opts: ["default", "slowy"]
                                cur: root.login === "slowy" ? 1 : 0
                                onPicked: i => root.setLogin(i === 1 ? "slowy" : "default")
                            }
                            Lb { text: (root.login === "slowy" ? "sddm · slowy theme" : "lightdm · endeavour default") + " · " + (root.loginBusy ? "waiting for authentication" : "applies on reboot or logout"); color: root.loginBusy ? Theme.fg : Theme.grey }
                            Lb { visible: root.loginError !== ""; text: root.loginError; color: Theme.red }
                            Lb { text: "fallback from a tty: sudo systemctl enable --force lightdm"; color: Theme.grey }
                        }
                    }
                }
            }
        }

        // chord capture: focus, then press modifiers + key. Escape cancels, Backspace restores the default
        component KeyCap: Item {
            id: cap
            property string ident: ""
            property string chord: ""
            width: Math.min(320, parent ? parent.width : 320)
            height: 38
            activeFocusOnTab: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { stage.forceActiveFocus(); e.accepted = true; return; }
                if (e.key === Qt.Key_Backspace) { Keybinds.clear(cap.ident); stage.forceActiveFocus(); e.accepted = true; return; }
                const mods = K.qtMods(e.modifiers);
                const key = K.qtKey(e.key, e.text);
                if (!mods.length || !key) return;
                Keybinds.set(cap.ident, K.chord(mods, key));
                stage.forceActiveFocus();
                e.accepted = true;
            }
            Rectangle {
                anchors.fill: parent
                radius: 12
                color: cap.activeFocus ? Theme.s2 : "transparent"
                border { width: 1; color: cap.activeFocus ? Theme.red : Theme.s2 }
                clip: true
            }
            Lb {
                anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 20; verticalCenter: parent.verticalCenter }
                horizontalAlignment: Text.AlignHCenter
                text: cap.chord
                color: cap.activeFocus ? Theme.fg : Theme.grey
                px: 11
                elide: Text.ElideRight
            }
            Rectangle {
                visible: cap.activeFocus
                anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 8 }
                width: 8
                height: 8
                radius: 4
                color: Theme.red
            }
            TapHandler { onTapped: cap.forceActiveFocus() }
        }

        // ---- KEYBIND: shell actions read from hyprctl binds -j; overrides live in demonshot/keybinds.json ----
        Page {
            k: 13
            caption: "keybind · shell actions · live hyprland binds"
            onVisibleChanged: if (visible) Keybinds.refresh()

            Flow {
                width: parent.width
                spacing: 12
                BentoCard {
                    title: "actions"
                    span: 2
                    Lb { width: parent.width; text: Keybinds.error || "super + i stays bound to settings until you change it"; color: Keybinds.error ? Theme.red : Theme.grey }
                    Repeater {
                        model: Keybinds.binds
                        SettingRow {
                            required property var modelData
                            label: Keybinds.label(modelData)
                            Lb { text: "chord"; color: Theme.mute; px: 10 }
                            KeyCap { ident: K.identity(modelData); chord: Keybinds.chordOf(modelData) }
                            Act { icon: root.icons.mode; text: "reset"; onHit: Keybinds.clear(K.identity(modelData)) }
                        }
                    }
                    Act { icon: root.icons.mode; text: "reset all"; onHit: Keybinds.resetAll() }
                }
                BentoCard {
                    title: "read only"
                    span: 2
                    Repeater {
                        model: Keybinds.readonlyBinds
                        SettingRow { required property var modelData; label: modelData.label; hint: modelData.reason }
                    }
                }
            }
        }

        // ---- ABOUT: the last section. What this config is, where it lives, who made it, what it runs on ----
        Page {
            k: 14
            caption: "about · slowy"
            onVisibleChanged: if (visible) uname.exec(["uname", "-r"])

            // the mark on its own, no card, no border
            Item {
                width: parent.width
                height: 180
                Image {
                    anchors.centerIn: parent
                    width: 170; height: 170
                    source: "../assets/warga_slowy_logo.svg"
                    sourceSize: Qt.size(170, 170)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }
            BentoCard {
                title: "config"
                span: 2
                SettingRow { label: "name"; Lb { text: root.meta.name || "slowy" } }
                SettingRow {
                    label: "repository"
                    Lb { width: parent.width; text: "https://github.com/WargaSlowy/slowy-env"; wrapMode: Text.WordWrap }
                }
                SettingRow { label: "author"; Lb { text: "arfy slowy" } }
                SettingRow {
                    label: "distro"
                    Lb {
                        width: parent.width
                        text: root.distro ? root.distro + (root.kernel ? " · " + root.kernel : "") : "reading /etc/os-release…"
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    // section on the right: only the selected one is visible (Tab visits only visible ones), appears from bottom to top.
    // A page scrolls when its controls outgrow the stage; short pages keep their natural height.
    // Convention: settings pages are responsive. Use Flow { width: parent.width } for wrap groups,
    // cap fixed widths with Math.min(desired, parent.width), and let Page/Flickable handle overflow.
    component BentoCard: Rectangle {
        id: card
        property string title: ""
        property int span: 1
        default property alias content: body.data
        width: span >= 2 || (parent && parent.width < 620) ? (parent ? parent.width : 600) : Math.floor(((parent ? parent.width : 600) - 12) / 2)
        radius: 24
        color: "transparent"
        border { width: 1; color: Theme.s2 }
        clip: true
        implicitHeight: col.implicitHeight + 36

        Column {
            id: col
            x: 18; y: 18
            width: parent.width - 36
            spacing: 28
            Lb { visible: card.title !== ""; text: card.title; color: Theme.grey; px: 11 }
            Flow { id: body; width: parent.width; spacing: 10 }
        }
    }

    // table-like setting row: label | controls, wraps on narrow width
    component SettingRow: Item {
        id: sr
        property string label: ""
        property string hint: ""
        default property alias content: body.data
        width: parent.width
        implicitHeight: row.y + row.implicitHeight + (hintLbl.visible ? hintLbl.implicitHeight + 4 : 0) + 6

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.s2
        }

        Flow {
            id: row
            width: parent.width
            y: 6
            spacing: 10

            Item {
                visible: sr.label !== ""
                width: Math.min(180, parent.width)
                height: Math.max(28, lbl.implicitHeight)
                Lb {
                    id: lbl
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    text: sr.label
                    color: Theme.grey
                    px: 11
                    wrapMode: Text.WordWrap
                }
            }

            Flow {
                id: body
                width: sr.label !== "" && parent.width >= 360 ? parent.width - Math.min(180, parent.width) - 10 : parent.width
                spacing: 10
            }
        }

        Lb {
            id: hintLbl
            visible: sr.hint !== ""
            y: row.y + row.implicitHeight + 4
            width: parent.width
            text: sr.hint
            color: Theme.mute
            px: 10
            wrapMode: Text.WordWrap
        }
    }

    component Page: Item {
        id: pageRoot
        required property int k
        property string caption
        x: Math.max(560, Math.min(800, stage.width - 1160))
        width: Math.min(1100, stage.width - x - 40)
        height: Math.min(content.implicitHeight + 20, stage.height - Math.max(220, 280 * root.rhs))
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: visible ? -Math.max(28, 36 * root.rhs) : 24
        visible: root.sel === k
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

        Flickable {
            id: flick
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: content.width
            contentHeight: content.implicitHeight + 20
            Column {
                id: content
                width: flick.width - 12
                spacing: 16
                bottomPadding: 8
                Lb { text: pageRoot.caption; bottomPadding: 8 }
            }
        }

        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 2 }
            width: 2
            visible: flick.contentHeight > flick.height
            color: Theme.s2
            Rectangle {
                width: 2
                height: Math.max(24, parent.height * flick.height / flick.contentHeight)
                y: (parent.height - height) * flick.contentY / Math.max(1, flick.contentHeight - flick.height)
                color: Theme.fg
            }
        }

        WheelHandler {
            // only pages that overflow take the wheel; dials on a fitting page keep their own wheel
            enabled: flick.contentHeight > flick.height
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY - e.angleDelta.y))
        }

        default property alias pageData: content.data
    }

    // screen in miniature 16:10: wallpaper (dot grid, if enabled) and bar; k is logical screen px in design px
    component Mini: Rectangle {
        id: mini
        readonly property real fit: width / 760
        readonly property real k: 760 / ((Rules.mon.w || 2880) / Math.max(Rules.scale, 1))
        // preview is 0.4 scale of the home clock, so the lower text shifts by the same factor as Home's textDrop
        readonly property real textDrop: Math.max(0, Theme.state.clockSize - 300) * 0.48
        default property alias content: inner.data
        width: Math.min(760, parent.width)
        height: 475 * fit
        radius: 24 * fit
        color: Theme.bg
        border { width: 1; color: Theme.s3 }
        clip: true
        Item {
            id: inner
            readonly property real textDrop: mini.textDrop
            width: 760
            height: 475
            scale: mini.fit
            transformOrigin: Item.TopLeft
            Rectangle {
                x: 14 * mini.k
                y: 14 * mini.k
                width: 64 * mini.k
                height: 475 - 28 * mini.k
                radius: width / 2
                color: Theme.s1
                border { width: 1; color: Theme.s2 }
            }
        }
    }

    // empty layout cell: 4 x 4 dimmed dots
    component Dots: Grid {
        columns: 4
        padding: 30
        spacing: 28
        Repeater {
            model: 16
            Rectangle { width: 6; height: 6; radius: 3; color: Theme.s3 }
        }
    }

    // widget in the home layout: circle or 40 square (scaled), icon as dots, name. Selected has a white outline,
    // focused is entirely white. If it does not fit, a pale outline
    component Tile: Rectangle {
        id: tile
        required property var modelData // { id, i, row, col, span, fits }
        property real cell: 168
        property real gap: 16
        readonly property bool on: home.cur === modelData.i
        readonly property bool hot: on && grid.activeFocus
        readonly property bool round: root.rounds.includes(modelData.id)
        width: modelData.span * cell + (modelData.span - 1) * gap
        height: cell
        radius: round ? cell / 2 : cell * 0.18
        color: hot ? Theme.fg : modelData.fits ? Theme.s1 : "transparent"
        border { width: on ? 2 : 1; color: on ? Theme.fg : modelData.fits ? Theme.s2 : Theme.mute }
        z: drag.active ? 1 : 0
        // without target the shift is in scene px, while Stage is scaled
        readonly property real dx: drag.activeTranslation.x / Theme.s
        readonly property real dy: drag.activeTranslation.y / Theme.s
        transform: Translate { x: drag.active ? tile.dx : 0; y: drag.active ? tile.dy : 0 }
        Behavior on color { ColorAnimation { duration: Theme.t } }

        Ring {
            visible: tile.round && tile.cell > 100
            anchors { fill: parent; margins: 10 }
            n: 40
            dot: 4
            f: 0.66
            on: tile.hot ? Theme.ink : Theme.fg
            off: tile.hot ? Theme.fade(Theme.ink, 0.15) : Theme.s3
        }
        Column {
            anchors.centerIn: parent
            spacing: 10
            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.icons[tile.modelData.id] ?? "?"
                font.pixelSize: tile.cell * 0.26
                color: tile.hot ? Theme.ink : tile.modelData.fits ? Theme.fg : Theme.grey
                layer.enabled: true
                layer.effect: Dm { step: 3 }
            }
            Lb { visible: tile.cell > 100; anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.id; px: 10; color: tile.hot ? Theme.ink : Theme.grey }
        }
        TapHandler { onTapped: home.tap(tile.modelData.i) }
        // the drop happens after the signal: a list change recreates the tiles, including this one
        DragHandler {
            id: drag
            target: null
            onActiveChanged: {
                if (active) {
                    home.cur = tile.modelData.i;
                    return;
                }
                const p = grid.mapFromItem(tile.parent, tile.x + tile.width / 2 + tile.dx, tile.y + tile.height / 2 + tile.dy);
                Qt.callLater(home.drop, tile.modelData.id, p);
            }
        }
    }

    // idle marker: stem to the scale, JetBrains Mono number and name. Drag along the scale, left/right for one minute; beyond 60 is never (0).
    // While dragging, local v is used; rules.json and hypridle are updated on release or after 400 ms of silence
    component Mark: Item {
        id: mk
        property int row
        property string label
        property int value
        property int v: value
        signal moved(int v)
        function put(m) {
            m = m > 60.5 ? 0 : Math.max(1, Math.round(m));
            if (m === v) return;
            v = m;
            wait.restart();
        }
        onValueChanged: if (!ma.pressed && !wait.running) v = value
        Timer { id: wait; interval: 400; onTriggered: if (!ma.pressed && mk.v !== mk.value) mk.moved(mk.v) }

        x: (v || 62) * 15
        y: row * 76
        width: 160
        height: 250 - y
        activeFocusOnTab: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Left) put(v ? v - 1 : 60);
            else if (e.key === Qt.Key_Right) put(v ? v + 1 : 61);
            else return;
            e.accepted = true;
        }
        Behavior on x { NumberAnimation { duration: 120 } }

        Rectangle { width: 1; height: parent.height; color: mk.activeFocus || ma.pressed ? Theme.fg : Theme.mute }
        Column {
            x: 12
            Num { text: mk.v || "—"; font.pixelSize: 44 }
            Lb { topPadding: 6; text: mk.label; px: 10; color: mk.activeFocus ? Theme.fg : Theme.grey }
        }
        MouseArea {
            id: ma
            width: parent.width
            height: 76
            preventStealing: true
            cursorShape: Qt.SizeHorCursor
            onPressed: mk.forceActiveFocus()
            onPositionChanged: e => mk.put(mapToItem(line, e.x, 0).x / 15)
            onReleased: {
                wait.stop();
                if (mk.v !== mk.value) mk.moved(mk.v);
            }
        }
    }

    // button: pill with an icon in a circle. Click, Enter, space
    component Act: Rectangle {
        id: act
        property string icon
        property string text
        signal hit
        width: actL.implicitWidth + 110
        height: 64
        radius: 32
        color: Theme.s2
        border { width: activeFocus ? 1 : 0; color: Theme.fg }
        activeFocusOnTab: true
        Keys.onPressed: e => {
            if (e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter && e.key !== Qt.Key_Space) return;
            act.hit();
            e.accepted = true;
        }
        Rectangle {
            x: 6
            y: 6
            width: 52
            height: 52
            radius: 26
            color: Theme.s3
            Icon { anchors.centerIn: parent; text: act.icon; font.pixelSize: 22 }
        }
        Lb { id: actL; x: 76; anchors.verticalCenter: parent.verticalCenter; text: act.text; color: act.activeFocus ? Theme.fg : Theme.grey }
        TapHandler { onTapped: act.hit() }
    }
}
