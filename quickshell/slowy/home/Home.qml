import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// "home screen" on the bottom layer, transparent: JetBrains Mono clock, greeting and widget bento. Grid, orb and wallpaper are below it, in Back.
// When a window opens, everything goes below it automatically. System polling and animations run only while the workspace is empty
PanelWindow {
    id: root

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "slowy-home"

    readonly property bool home: (Hyprland.focusedWorkspace?.toplevels.values.length ?? 0) === 0
    Binding { target: SysStats; property: "detailed"; value: root.home || Sys.deckOpen }
    // not in the delegate: a destroyed Binding does not return its value; removing the widget would leave cava running forever
    Binding { target: Cava; property: "active"; value: root.home && bento.model.some(w => w.id === "cava") }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var en: Qt.locale("en_US")

    // blinking colon at two frames per second instead of an animation on every vsync
    property bool dim: false
    Timer { running: root.home && Theme.state.blink; interval: 500; repeat: true; onTriggered: root.dim = !root.dim }

    readonly property var player: Media.player
    readonly property var buds: Bluetooth.devices.values.find(d => d.connected && d.batteryAvailable) ?? null
    // keep the lower text below the clock at any clock size; zero at the default 300 so the layout is unchanged there
    readonly property real textDrop: Math.max(0, Theme.state.clockSize - 300) * 1.2
    property var hist: [] // cpu for one minute: 34 matrix columns
    Connections {
        target: SysStats
        function onCpuChanged() { root.hist = root.hist.concat([SysStats.cpu]).slice(-34); }
    }

    // dock apps (scrollable strip below notifications)
    property var dockApps: []
    Timer {
        id: dockAppsTimer
        interval: 300
        running: true
        onTriggered: {
            const g = [["zen","\u{F0239}"],["firefox","\u{F0239}"],["helium","\u{F0239}"],["chrom","\u{F059F}"],["kitty","\u{F018D}"],["foot","\u{F018D}"],["spotify","\u{F04C7}"],["telegram","\u{F2C6}"],["codium","\u{F0A1E}"],["code","\u{F0A1E}"],["steam","\u{F04D3}"],["discord","\u{F066F}"],["vesktop","\u{F066F}"],["thunar","\u{F024B}"],["nautilus","\u{F024B}"],["files","\u{F024B}"],["settings","\u{F0493}"],["obsidian","\u{F082E}"]];
            function slowyIcon(key) { return g.find(x => key.toLowerCase().includes(x[0]))?.[1] ?? ""; }
            function map(e) { return { name: e.name, src: e.icon ? Quickshell.iconPath(e.icon, true) : "", glyph: slowyIcon(e.id + " " + e.name), run: () => root.safeLaunch(e) }; }
            const all = DesktopEntries.applications.values.filter(e => !e.noDisplay);
            const ids = Theme.state.dockIds ?? [];
            if (ids.length > 0) {
                const byId = new Map(all.map(e => [e.id, e]));
                root.dockApps = ids.map(id => byId.get(id)).filter(Boolean).map(map);
            } else {
                root.dockApps = all.map(map).sort((a, b) => a.name.localeCompare(b.name)).slice(0, 24);
            }
        }
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { dockAppsTimer.restart(); } }
    Connections { target: Theme.state; function onDockIdsChanged() { dockAppsTimer.restart(); } }

    function week(d) { // ISO week
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property string hello: { const h = clock.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }

    readonly property bool asRoot: Quickshell.env("USER") === "root"
    function safeLaunch(e) {
        if (!asRoot) { e.execute(); return; }
        const id = (e.id || "").replace(/\.desktop$/, "");
        const uid = 1000;
        const env = `XDG_RUNTIME_DIR=/run/user/${uid} WAYLAND_DISPLAY=${Quickshell.env("WAYLAND_DISPLAY") || "wayland-1"} DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/${uid}/bus DISPLAY=${Quickshell.env("DISPLAY") || ":0"}`;
        Hyprland.dispatch(`exec runuser -u arfyslowy -- env ${env} gtk-launch ${id}`);
    }

    Stage {
        id: stage

        Row {
            visible: Theme.state.showHomeClock
            x: 182
            y: 150
            Num { text: Theme.hh(clock.date); font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize }
            Num { text: ":"; font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize; opacity: Theme.state.blink && root.dim ? 0.2 : 1 }
            Num { text: Qt.formatTime(clock.date, "mm"); font.family: Theme.state.clockFont; font.pixelSize: Theme.state.clockSize }
        }
        Lb {
            visible: Theme.state.showHomeMeta
            x: 190
            y: 448 + root.textDrop
            text: `${root.en.toString(clock.date, "dddd · d MMMM")} · week ${root.week(clock.date)}`
            px: 14
            font.family: Theme.state.metaFont
        }
        Text {
            visible: Theme.state.showHomeGreet
            x: 188
            y: 515 + root.textDrop
            textFormat: Text.StyledText
            text: `${root.hello},<br><font color="${Theme.grey}">${Theme.state.name || Quickshell.env("USER")}.</font>`
            font { family: Theme.state.greetFont; pixelSize: 54; weight: Font.Light; letterSpacing: -1 }
            lineHeight: 1.1
            color: Theme.fg
        }
        Row {
            visible: Theme.state.showHomeMeta
            x: 190
            y: 720 + root.textDrop
            spacing: 40
            Meta { icon: "\u{F009A}"; text: `${Notes.list.length} notifications` }
            Meta { visible: Weather.ok; icon: Weather.slowy(Weather.now?.code ?? 0, Weather.now?.day); text: `${Math.round(Weather.now?.temp ?? 0)}° ${Weather.name(Weather.now?.code)}` }
            Meta { visible: !!root.buds; icon: "\u{F02CB}"; text: `${root.buds?.name ?? ""} · ${Math.round((root.buds?.battery ?? 0) * 100)}%` }
        }

        // dock-like scrollable app strip below notifications
        Rectangle {
            visible: Theme.state.showHomeDock && root.dockApps.length > 0
            x: 190
            y: 769 + root.textDrop
            width: 6 * 52 + 5 * 8 + 24
            height: 84
            radius: Theme.state.dockRadius ?? 20
            color: Qt.rgba(Theme.s1.r, Theme.s1.g, Theme.s1.b, (Theme.state.dockBgOpacity ?? 100) / 100)
            border { width: (Theme.state.dockEdge ?? true) ? (Theme.state.dockEdgeWidth ?? 1) : 0; color: "white" }
            clip: true

            Flickable {
                id: dockFlick
                anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 20; bottomMargin: 12 }
                clip: true
                contentWidth: dockRow.width
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                property real mouseContentX: -1
                HoverHandler {
                    id: dockHover
                    onPointChanged: dockFlick.mouseContentX = point.position.x + dockFlick.contentX
                    onHoveredChanged: if (!hovered) dockFlick.mouseContentX = -1
                }
                Connections { target: dockFlick; function onContentXChanged() { if (dockHover.hovered) dockFlick.mouseContentX = dockHover.point.position.x + dockFlick.contentX } }
                NumberAnimation { id: dockScroll; target: dockFlick; property: "contentX"; duration: 180; easing.type: Easing.OutCubic }
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        const dx = event.angleDelta.y !== 0 ? -event.angleDelta.y : -event.angleDelta.x;
                        const max = Math.max(0, dockFlick.contentWidth - dockFlick.width);
                        const from = dockScroll.running ? dockScroll.to : dockFlick.contentX;
                        dockScroll.to = Math.max(0, Math.min(max, from + dx * 0.8));
                        dockScroll.restart();
                        event.accepted = true;
                    }
                }
                Row {
                    id: dockRow
                    spacing: 8
                    Repeater {
                        model: root.dockApps
                        delegate: Rectangle {
                            required property int index
                            required property var modelData
                            readonly property real dockCenter: index * 60 + 26
                            readonly property real dockDist: dockFlick.mouseContentX < 0 ? 999 : Math.abs(dockCenter - dockFlick.mouseContentX)
                            readonly property real dockScale: dockFlick.mouseContentX < 0 ? 1 : Math.max(1, 1.5 - dockDist / 140)
                            width: 52
                            height: 52
                            radius: 26
                            scale: dockScale
                            transformOrigin: Item.Bottom
                            z: dockDist < 30 ? 2 : 1
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            color: dockTap.hovered ? Theme.s2 : "transparent"
                            Image {
                                anchors.centerIn: parent
                                visible: modelData && modelData.src !== ""
                                source: modelData ? modelData.src : ""
                                width: 30
                                height: 30
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                            Icon {
                                anchors.centerIn: parent
                                visible: modelData && modelData.src === "" && modelData.glyph !== ""
                                text: modelData ? modelData.glyph : ""
                                font.pixelSize: 24
                                color: Theme.fg
                            }
                            Lb {
                                anchors.centerIn: parent
                                visible: modelData && modelData.src === "" && modelData.glyph === ""
                                text: modelData ? (modelData.name || "?").slice(0, 1).toUpperCase() : "?"
                                px: 14
                            }
                            HoverHandler { id: dockTap; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: if (modelData && modelData.run) modelData.run() }
                        }
                    }
                }
            }
        }

        // bento: 220 cells, 20 gap, 3×3 grid. Positions come from Theme.state.widgetSlots (settings), widths from Theme.kinds.
        // Each id is rendered once at its first slot; empty cells stay empty. A square with radius 40 or a circle; no other shapes exist
        Repeater {
            id: bento
            model: {
                const out = [], seen = [];
                const slots = Theme.state.widgetSlots ?? [];
                for (let cell = 0; cell < slots.length && cell < 9; cell++) {
                    const id = slots[cell];
                    if (!id || !Theme.kinds[id] || seen.includes(id)) continue;
                    seen.push(id);
                    out.push({ id, x: 1140 + (cell % 3) * 240, y: 150 + Math.floor(cell / 3) * 240 });
                }
                return out;
            }
            Loader {
                required property var modelData
                x: modelData.x
                y: modelData.y
                sourceComponent: ({ weather: weatherW, calendar: calendarW, focus: focusW, cpu: cpuW, ram: ramW, gpu: gpuW, disk: diskW,
                                    battery: batteryW, buds: budsW, player: playerW, system: systemW, cava: cavaW })[modelData.id] ?? null
            }
        }

        // weather
        Component {
            id: weatherW
            W {
                round: true
                Column {
                    anchors.centerIn: parent
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Weather.slowy(Weather.now?.code ?? 3, Weather.now?.day)
                        font.pixelSize: 78
                        layer.enabled: true
                        layer.effect: Dm { step: 4 }
                    }
                    Num { anchors.horizontalCenter: parent.horizontalCenter; topPadding: lead + 6; text: Weather.ok ? Math.round(Weather.now.temp) + "°" : "--"; font.pixelSize: 66 }
                    Lb {
                        anchors.horizontalCenter: parent.horizontalCenter
                        topPadding: 8
                        width: Math.min(implicitWidth, 160) // circle chord at this height
                        elide: Text.ElideRight
                        text: Weather.ok ? `${Weather.name(Weather.now.code)} · ${Math.round(Weather.days[0]?.min)}°/${Math.round(Weather.days[0]?.max)}°` : "no sky"
                    }
                }
            }
        }

        // calendar
        Component {
            id: calendarW
            W {
                Column {
                    x: 24
                    y: 24
                    width: parent.width - 48
                    Lb { text: root.en.monthName(clock.date.getMonth()) }
                    Num { topPadding: lead + 8; text: clock.date.getDate(); font.pixelSize: 118 }
                    Row {
                        width: parent.width
                        topPadding: 14
                        Repeater {
                            model: ["M", "T", "W", "T", "F", "S", "S"]
                            Text {
                                required property string modelData
                                required property int index
                                readonly property bool today: (clock.date.getDay() + 6) % 7 === index
                                width: parent.width / 7
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                font { family: Theme.mono; pixelSize: 11 }
                                color: today ? Theme.fg : Theme.grey
                                Rectangle { visible: parent.today; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: 10; height: 2; color: Theme.fg }
                            }
                        }
                    }
                }
            }
        }

        // focus timer: right-click to configure ntfy push
        Component {
            id: focusW
            W {
                id: fw
                property bool ntfyOpen: false
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: fw.ntfyOpen = !fw.ntfyOpen }

                Column {
                    anchors { fill: parent; margins: 20 }
                    Item {
                        width: parent.width
                        height: 28
                        Lb {
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                            text: Focus.running ? (Focus.isBreak ? "break" : "focus") : Focus.paused ? "paused" : "ready"
                            color: Focus.running ? Theme.fg : Theme.grey
                            px: 10
                        }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: playHov.hovered ? Theme.s3 : Theme.s2
                                Icon { anchors.centerIn: parent; text: Focus.running ? "\u{F03E4}" : "\u{F040A}"; color: Theme.fg }
                                HoverHandler { id: playHov; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.toggle() }
                            }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: resetHov.hovered ? Theme.s3 : Theme.s2
                                Icon { anchors.centerIn: parent; text: "\u{F0450}"; color: Focus.running || Focus.paused ? Theme.fg : Theme.grey }
                                HoverHandler { id: resetHov; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.reset() }
                            }
                        }
                    }
                    Item {
                        width: parent.width
                        height: 74
                        Num {
                            anchors.centerIn: parent
                            text: Focus.mmss(Focus.left)
                            font.pixelSize: 44
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Focus.toggle() }
                    }
                    Seg { width: parent.width; height: 6; n: 24; f: Focus.f }
                    Item { width: 1; height: 14 }
                    Row {
                        width: parent.width
                        spacing: 6
                        Lb { anchors.verticalCenter: parent.verticalCenter; width: 44; text: "focus"; px: 10 }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: minusHov.hovered ? Theme.s3 : Theme.s2
                            Text { anchors.centerIn: parent; text: "-"; font { family: Theme.mono; pixelSize: 16 } color: Theme.fg }
                            HoverHandler { id: minusHov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Focus.setFocus(Focus.focusMinutes - 1) }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52
                            horizontalAlignment: Text.AlignHCenter
                            text: String(Focus.focusMinutes)
                            font { family: Theme.mono; pixelSize: 13 }
                            color: Theme.fg
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: plusHov.hovered ? Theme.s3 : Theme.s2
                            Text { anchors.centerIn: parent; text: "+"; font { family: Theme.mono; pixelSize: 16 } color: Theme.fg }
                            HoverHandler { id: plusHov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Focus.setFocus(Focus.focusMinutes + 1) }
                        }
                    }
                    Row {
                        width: parent.width
                        spacing: 6
                        Lb { anchors.verticalCenter: parent.verticalCenter; width: 44; text: "break"; px: 10 }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: bMinusHov.hovered ? Theme.s3 : Theme.s2
                            Text { anchors.centerIn: parent; text: "-"; font { family: Theme.mono; pixelSize: 16 } color: Theme.fg }
                            HoverHandler { id: bMinusHov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Focus.setBreak(Focus.breakMinutes - 1) }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52
                            horizontalAlignment: Text.AlignHCenter
                            text: String(Focus.breakMinutes)
                            font { family: Theme.mono; pixelSize: 13 }
                            color: Theme.fg
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: bPlusHov.hovered ? Theme.s3 : Theme.s2
                            Text { anchors.centerIn: parent; text: "+"; font { family: Theme.mono; pixelSize: 16 } color: Theme.fg }
                            HoverHandler { id: bPlusHov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Focus.setBreak(Focus.breakMinutes + 1) }
                        }
                    }
                }

                Rectangle {
                    visible: fw.ntfyOpen
                    anchors.fill: parent
                    radius: fw.radius
                    color: Theme.fade(Theme.bg, 0.96)
                    border { width: 1; color: Theme.s3 }
                    onVisibleChanged: if (visible) topicInput.text = Focus.ntfyTopic
                    Column {
                        anchors { fill: parent; margins: 20 }
                        spacing: 10
                        Lb { text: "android push"; px: 10 }
                        Row {
                            width: parent.width
                            spacing: 8
                            Rectangle {
                                width: 44; height: 26; radius: 13
                                color: Focus.ntfyEnabled ? Theme.fg : Theme.s3
                                Rectangle {
                                    x: Focus.ntfyEnabled ? parent.width - width - 3 : 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 20; height: 20; radius: 10
                                    color: Focus.ntfyEnabled ? Theme.bg : Theme.fg
                                }
                                TapHandler { onTapped: { Focus.ntfyEnabled = !Focus.ntfyEnabled; Focus.sync(); } }
                            }
                            Lb { anchors.verticalCenter: parent.verticalCenter; text: Focus.ntfyEnabled ? "ntfy.sh" : "off"; px: 10; color: Theme.grey }
                        }
                        Lb { text: "topic"; px: 10; color: Theme.grey }
                        Rectangle {
                            width: parent.width; height: 34; radius: 10
                            color: Theme.s2
                            border { width: 1; color: topicInput.activeFocus ? Theme.fg : Theme.s3 }
                            TextInput {
                                id: topicInput
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                verticalAlignment: Text.AlignVCenter
                                text: Focus.ntfyTopic
                                font { family: Theme.mono; pixelSize: 13 }
                                color: Theme.fg
                                clip: true
                                onTextEdited: { Focus.ntfyTopic = text.trim(); Focus.sync(); }
                                onEditingFinished: {
                                    const t = text.trim() || "pomodoro";
                                    Focus.ntfyTopic = t;
                                    text = t;
                                    Focus.sync();
                                }
                            }
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: "Break selesai dikirim ke ntfy.sh/" + (Focus.ntfyTopic || "pomodoro")
                            font { family: Theme.mono; pixelSize: 11 }
                            color: Theme.grey
                        }
                        Item { width: 1; height: 8 }
                        Rectangle {
                            width: parent.width; height: 30; radius: 10
                            color: closeNtfy.hovered ? Theme.s3 : Theme.s2
                            Lb { anchors.centerIn: parent; text: "close"; px: 10 }
                            HoverHandler { id: closeNtfy; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: fw.ntfyOpen = false }
                        }
                    }
                }
            }
        }

        // rings: cpu, memory, video card, disk, battery
        Component { id: cpuW; RingW { f: SysStats.cpu; value: Math.round(SysStats.cpu * 100); label: "cpu %" } }
        Component { id: ramW; RingW { f: SysStats.mem; value: Math.round(SysStats.mem * 100); label: "ram %" } }
        Component { id: gpuW; RingW { f: SysStats.gpu; value: Math.round(SysStats.gpu * 100); label: `gpu · ${Math.round(SysStats.gpuTemp)}°` } }
        Component { id: diskW; RingW { f: SysStats.disks[0]?.used ?? 0; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100); label: "disk %" } }
        Component {
            id: batteryW
            RingW {
                readonly property var bat: UPower.displayDevice
                f: bat.percentage
                value: Math.round(bat.percentage * 100)
                label: bat.state === UPowerDeviceState.Charging ? "charging" : "battery"
                on: bat.state !== UPowerDeviceState.Charging && bat.percentage < 0.15 ? Theme.red : Theme.fg
            }
        }

        // player: cover in dots rotates while playing
        Component {
            id: playerW
            W {
                span: 2
                Item {
                    id: art
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    width: 164
                    height: 164
                    property real turn: 0
                    Timer { running: root.home && Media.playing; interval: 33; repeat: true; onTriggered: art.turn = (art.turn + 360 / 14 / 30) % 360 }
                    Art { anchors.fill: parent; rotation: art.turn; url: root.player?.trackArtUrl ?? ""; step: 6 }
                }
                Column {
                    anchors { left: art.right; leftMargin: 26; right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
                    Lb { text: `now playing · ${root.player?.identity ?? "silence"}`; width: parent.width; elide: Text.ElideRight }
                    Text {
                        width: parent.width
                        topPadding: 10
                        elide: Text.ElideRight
                        text: root.player?.trackTitle || "Nothing on"
                        font { family: Theme.ui; pixelSize: 26; weight: Font.DemiBold }
                        color: Theme.fg
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.player?.trackArtist ?? ""
                        font { family: Theme.ui; pixelSize: 15 }
                        color: Theme.grey
                    }
                    Item { width: 1; height: 18 }
                    Seg { width: parent.width; height: 6; n: 24; f: root.player?.lengthSupported && root.player.length > 0 ? Media.position / root.player.length : 0 } // firefox does not report length
                    Item { width: 1; height: 16 }
                    Controls { size: 22; play: 52 }
                }
            }
        }

        // earbuds as a ring; if absent, volume
        Component {
            id: budsW
            W {
                round: true
                Ring { anchors { fill: parent; margins: 4 } f: root.buds ? root.buds.battery : Sys.vol }
                Column {
                    anchors.centerIn: parent
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; text: root.buds ? "\u{F02CB}" : "\u{F057E}"; font.pixelSize: 30 }
                    Num { anchors.horizontalCenter: parent.horizontalCenter; topPadding: lead + 8; text: Math.round((root.buds ? root.buds.battery : Sys.vol) * 100); font.pixelSize: 54 }
                    Lb {
                        anchors.horizontalCenter: parent.horizontalCenter
                        topPadding: 6
                        width: 130
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: root.buds?.name ?? "volume"
                    }
                }
            }
        }

        // cava as a matrix in a circle, like Slowy Matrix on the back of Nothing Phone (3): bass in the center, highs toward the edges, bars grow
        // upward and downward from the middle. Silence shows unlit dots. cava runs only while home is visible
        Component {
            id: cavaW
            W {
                round: true
                Grid {
                    anchors.centerIn: parent
                    columns: 15
                    spacing: 4
                    Repeater {
                        model: 15 * 15
                        Rectangle {
                            required property int index
                            readonly property int cx: index % 15 - 7
                            readonly property int cy: Math.floor(index / 15) - 7
                            readonly property int half: Math.floor(Math.sqrt(7.5 * 7.5 - cx * cx)) // half-height of a column inside the circle
                            readonly property real v: Cava.bars[Math.abs(cx)] ?? 0
                            width: 8
                            height: 8
                            radius: 4
                            // outside the circle it is transparent, not invisible: Grid would shift the others
                            color: Math.abs(cy) > half ? "transparent" : Math.abs(cy) < v * (half + 1) ? Theme.fg : Theme.s3
                        }
                    }
                }
            }
        }

        // system: numbers and cpu graph as a matrix
        Component {
            id: systemW
            W {
                span: 3
                Grid {
                    x: 34
                    anchors.verticalCenter: parent.verticalCenter
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 22
                    Stat { label: "cpu"; value: Math.round(SysStats.cpu * 100) + "%" }
                    Stat { label: "mem"; value: SysStats.memUsed.toFixed(1) + "G" }
                    Stat { label: "gpu"; value: Math.round(SysStats.gpuTemp) + "°" }
                    Stat { label: "disk"; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100) + "%" }
                }
                Column {
                    x: 344
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 34
                    spacing: 12
                    Lb { text: "cpu · 60 s" }
                    // the top dot of a column is white, the rest below are grey
                    Grid {
                        id: spark
                        width: parent.width
                        columns: 34
                        spacing: 4
                        readonly property real d: (width - 33 * spacing) / 34
                        Repeater {
                            model: 34 * 8
                            Rectangle {
                                required property int index
                                readonly property int x_: index % 34
                                readonly property int up: 8 - Math.floor(index / 34) // 8 at the top ... 1 at the bottom
                                readonly property int h: Math.round(1 + 6 * (root.hist[x_ - 34 + root.hist.length] ?? 0))
                                width: spark.d
                                height: spark.d
                                radius: spark.d / 2
                                color: up === h ? Theme.fg : up < h ? Theme.grey : Theme.s2
                            }
                        }
                    }
                }
            }
        }
    }

    component W: Rectangle {
        property int span: 1
        property bool round
        width: span * 220 + (span - 1) * 20
        height: 220
        radius: round ? 110 : 40
        color: Theme.s1
        border { width: 1; color: Theme.s2 }
    }
    // round widget: ring of dots lit by fraction f, number and label in the center
    component RingW: Rectangle {
        id: rw
        property real f
        property string value
        property string label
        property color on: Theme.fg
        width: 220
        height: 220
        radius: 110
        color: Theme.s1
        border { width: 1; color: Theme.s2 }
        Ring { anchors { fill: parent; margins: 4 } f: rw.f; on: rw.on }
        Column {
            anchors.centerIn: parent
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: rw.value; font.pixelSize: 72 }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 8; text: rw.label }
        }
    }
    component Meta: Row {
        property string icon
        property string text
        spacing: 10
        Icon { anchors.verticalCenter: parent.verticalCenter; text: parent.icon; font.pixelSize: 16 }
        Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.text; font.family: Theme.state.metaFont }
    }
    component Stat: Column {
        property string label
        property string value
        width: 130
        Lb { text: parent.label }
        Num { topPadding: lead + 6; text: parent.value }
    }
}
