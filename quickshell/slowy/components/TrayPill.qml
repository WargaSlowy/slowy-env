import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

Item {
    id: root
    property bool vert: false
    readonly property var items: SystemTray.items.values
    visible: items.length > 0
    implicitWidth: vert ? 18 : row.implicitWidth
    implicitHeight: vert ? col.implicitHeight : 18

    Row {
        id: row
        visible: !root.vert
        anchors.centerIn: parent
        spacing: 10
        Repeater {
            model: root.items
            Item {
                id: trayItem
                required property var modelData
                width: 18; height: 18
                anchors.verticalCenter: parent.verticalCenter
                IconImage {
                    anchors.fill: parent
                    source: trayItem.modelData.icon
                    implicitSize: 18
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) trayItem.modelData.activate();
                        else trayItem.modelData.secondaryActivate();
                    }
                }
            }
        }
    }

    Column {
        id: col
        visible: root.vert
        anchors.centerIn: parent
        spacing: 10
        Repeater {
            model: root.items
            Item {
                id: trayItemV
                required property var modelData
                width: 18; height: 18
                anchors.horizontalCenter: parent.horizontalCenter
                IconImage {
                    anchors.fill: parent
                    source: trayItemV.modelData.icon
                    implicitSize: 18
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) trayItemV.modelData.activate();
                        else trayItemV.modelData.secondaryActivate();
                    }
                }
            }
        }
    }
}
