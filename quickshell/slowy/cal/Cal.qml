import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// calendar and focus timer: click the clock notch. A 440 panel at the top center drops from the notch like a dynamic island.
// Month as a 7×6 grid (today is a white circle); arrows and ←→ change months; click the month to return to today. Below, the timer:
// the dot ring fills clockwise, duration presets in hours, start/pause (and space), reset. While running, Slowy fills the bottom strip.
// Esc or a click outside closes it
PanelWindow {
    id: root

    property bool open: false
    function toggle() { open = !open; }
    function close() { open = false; }
    property int shift: 0 // months from the current one
    onOpenChanged: if (open) shift = 0

    property real t: open ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "slowy-cal"

    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property var en: Qt.locale("en_US")
    readonly property var month: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7 // days of the previous month before Monday

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.35 * root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        Rectangle {
            id: panel
            // dynamic island: grows out of the center bar clock and drops down, instead of sliding in from the left
            x: Math.round((parent.width - width) / 2)
            y: 56
            width: 440
            height: col.height + 52
            opacity: root.t
            transformOrigin: Item.Top
            scale: 0.18 + 0.82 * root.t
            radius: 36
            color: Theme.s1
            border { width: 1; color: Theme.s2 }
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.close();
                else if (e.key === Qt.Key_Left) root.shift--;
                else if (e.key === Qt.Key_Right) root.shift++;
                else if (e.key === Qt.Key_Space) Focus.toggle();
                else return;
                e.accepted = true;
            }
            MouseArea { anchors.fill: parent } // clicking the panel does not close it

            Column {
                id: col
                x: 26
                y: 26
                width: parent.width - 52
                spacing: 18

                Item {
                    width: parent.width
                    height: 44
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        Num { anchors.verticalCenter: parent.verticalCenter; text: root.en.standaloneMonthName(root.month.getMonth(), Locale.ShortFormat); font.pixelSize: 44 }
                        Lb { anchors.verticalCenter: parent.verticalCenter; text: root.month.getFullYear() }
                        TapHandler { onTapped: root.shift = 0 }
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 10
                        Round { icon: "\u{F0141}"; onClicked: root.shift-- }
                        Round { icon: "\u{F0142}"; onClicked: root.shift++ }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 7
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        Text {
                            required property string modelData
                            width: col.width / 7
                            height: 28
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font { family: Theme.mono; pixelSize: 11 }
                            color: Theme.grey
                        }
                    }
                    Repeater {
                        model: 42
                        Item {
                            id: day
                            required property int index
                            readonly property var d: new Date(root.month.getFullYear(), root.month.getMonth(), index - root.lead + 1)
                            readonly property bool own: d.getMonth() === root.month.getMonth()
                            readonly property bool today: d.toDateString() === clock.date.toDateString()
                            width: col.width / 7
                            height: 46
                            Rectangle { anchors.centerIn: parent; visible: day.today; width: 38; height: 38; radius: 19; color: Theme.fg }
                            Text {
                                anchors.centerIn: parent
                                text: day.d.getDate()
                                font { family: Theme.mono; pixelSize: 14 }
                                color: day.today ? Theme.ink : !day.own ? Theme.mute : day.index % 7 > 4 ? Theme.grey : Theme.fg
                            }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.s2 }

                Row {
                    spacing: 24
                    Item {
                        width: 164
                        height: 164
                        Ring { anchors.fill: parent; n: 44; dot: 5; f: Focus.f }
                        Column {
                            anchors.centerIn: parent
                            Num { anchors.horizontalCenter: parent.horizontalCenter; text: Focus.mmss(Focus.left); font.pixelSize: 38 }
                            Lb {
                                anchors.horizontalCenter: parent.horizontalCenter
                                topPadding: 10
                                text: Focus.running ? (Focus.isBreak ? "break" : "focus") : Focus.paused ? "paused" : "ready"
                                color: Focus.running ? Theme.fg : Theme.grey
                                px: 10
                            }
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 16
                        Row {
                            spacing: 8
                            Lb { anchors.verticalCenter: parent.verticalCenter; text: "ntfy"; px: 10 }
                            Rectangle {
                                width: 44; height: 26; radius: 13
                                anchors.verticalCenter: parent.verticalCenter
                                color: Focus.ntfyEnabled ? Theme.fg : Theme.s3
                                Rectangle {
                                    x: Focus.ntfyEnabled ? parent.width - width - 3 : 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 20; height: 20; radius: 10
                                    color: Focus.ntfyEnabled ? Theme.bg : Theme.fg
                                }
                                TapHandler { onTapped: { Focus.ntfyEnabled = !Focus.ntfyEnabled; Focus.sync(); } }
                            }
                            Rectangle {
                                width: 150; height: 32; radius: 10
                                color: Theme.s2
                                border { width: 1; color: calNtfyTopic.activeFocus ? Theme.fg : Theme.s3 }
                                TextInput {
                                    id: calNtfyTopic
                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                    verticalAlignment: Text.AlignVCenter
                                    text: Focus.ntfyTopic
                                    font { family: Theme.mono; pixelSize: 12 }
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
                        }
                        Row {
                            spacing: 8
                            Lb { text: "focus · min"; px: 10 }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: decFH.hovered ? Theme.s3 : Theme.s2
                                Text { anchors.centerIn: parent; text: "−"; font { family: Theme.mono; pixelSize: 14 } color: Theme.fg }
                                HoverHandler { id: decFH; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.setFocus(Focus.focusMinutes - 1) }
                            }
                            Lb { width: 36; horizontalAlignment: Text.AlignHCenter; text: String(Focus.focusMinutes); px: 13 }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: incFH.hovered ? Theme.s3 : Theme.s2
                                Text { anchors.centerIn: parent; text: "+"; font { family: Theme.mono; pixelSize: 14 } color: Theme.fg }
                                HoverHandler { id: incFH; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.setFocus(Focus.focusMinutes + 1) }
                            }
                            Row {
                                spacing: 8
                                Repeater {
                                    model: [{ label: "25m", h: 25 / 60 }, { label: "1h", h: 1 }, { label: "2h", h: 2 }, { label: "4h", h: 4 }]
                                    Rectangle {
                                        id: chip
                                        required property var modelData
                                        readonly property bool on: Math.abs(Focus.focusHours - chip.modelData.h) < 0.001
                                        width: 44
                                        height: 44
                                        radius: 22
                                        color: on ? Theme.fg : chipHov.hovered ? Theme.s3 : Theme.s2
                                        Text { anchors.centerIn: parent; text: chip.modelData.label; font { family: Theme.mono; pixelSize: 13 } color: chip.on ? Theme.ink : Theme.fg }
                                        HoverHandler { id: chipHov; cursorShape: Qt.PointingHandCursor }
                                        TapHandler { onTapped: Focus.setFocusHours(chip.modelData.h) }
                                    }
                                }
                            }
                        }
                        Row {
                            spacing: 8
                            Lb { text: "break · min"; px: 10 }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: decBH.hovered ? Theme.s3 : Theme.s2
                                Text { anchors.centerIn: parent; text: "−"; font { family: Theme.mono; pixelSize: 14 } color: Theme.fg }
                                HoverHandler { id: decBH; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.setBreak(Focus.breakMinutes - 1) }
                            }
                            Lb { width: 36; horizontalAlignment: Text.AlignHCenter; text: String(Focus.breakMinutes); px: 13 }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: incBH.hovered ? Theme.s3 : Theme.s2
                                Text { anchors.centerIn: parent; text: "+"; font { family: Theme.mono; pixelSize: 14 } color: Theme.fg }
                                HoverHandler { id: incBH; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.setBreak(Focus.breakMinutes + 1) }
                            }
                            Row {
                                spacing: 8
                                Repeater {
                                    model: [{ label: "5m", h: 5 / 60 }, { label: "15m", h: 0.25 }, { label: "30m", h: 0.5 }, { label: "1h", h: 1 }]
                                    Rectangle {
                                        id: breakChip
                                        required property var modelData
                                        readonly property bool on: Math.abs(Focus.breakHours - breakChip.modelData.h) < 0.001
                                        width: 44
                                        height: 44
                                        radius: 22
                                        color: on ? Theme.fg : breakChipHov.hovered ? Theme.s3 : Theme.s2
                                        Text { anchors.centerIn: parent; text: breakChip.modelData.label; font { family: Theme.mono; pixelSize: 13 } color: breakChip.on ? Theme.ink : Theme.fg }
                                        HoverHandler { id: breakChipHov; cursorShape: Qt.PointingHandCursor }
                                        TapHandler { onTapped: Focus.setBreakHours(breakChip.modelData.h) }
                                    }
                                }
                            }
                        }
                        Row {
                            spacing: 10
                            Rectangle {
                                width: 146
                                height: 44
                                radius: 22
                                color: Focus.running ? Theme.s2 : Theme.fg
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; text: Focus.running ? "\u{F03E4}" : "\u{F040A}"; color: Focus.running ? Theme.fg : Theme.ink }
                                    Lb {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Focus.running ? "pause" : Focus.paused ? "resume" : "start"
                                        color: Focus.running ? Theme.fg : Theme.ink
                                    }
                                }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Focus.toggle() }
                            }
                            Round { icon: "\u{F0450}"; opacity: Focus.running || Focus.paused ? 1 : 0.4; onClicked: Focus.reset() }
                        }
                    }
                }
            }
        }
    }

    component Round: Rectangle {
        property string icon
        signal clicked
        width: 44
        height: 44
        radius: 22
        color: Theme.s2
        Icon { anchors.centerIn: parent; text: parent.icon }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.clicked() }
    }
}
