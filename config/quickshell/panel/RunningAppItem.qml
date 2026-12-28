import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core

Rectangle {
    id: root

    required property var app
    required property bool active
    // Matching tray item, if any: right-click opens its menu.
    property var trayItem: null
    signal focusRequested(string windowId)

    Layout.preferredWidth: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    radius: Theme.pillRadius
    // Flat: no box for the focused app, only a thin accent line under the icon.
    color: appMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
    border.color: appMouse.containsMouse ? Theme.controlHoverBorder : Theme.transparent
    border.width: appMouse.containsMouse ? Theme.pillBorderWidth : 0

    Rectangle {
        visible: root.active
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: Theme.trayIconSize - 4
        height: 2
        radius: 1
        color: Theme.controlSelectedBorder
    }

    IconImage {
        anchors.centerIn: parent
        width: Theme.trayIconSize
        height: Theme.trayIconSize
        source: Icons.launcherIcon(root.app.appClass)
    }

    QsMenuAnchor {
        id: trayMenu

        menu: root.trayItem ? root.trayItem.menu : null
        anchor.item: root
    }

    MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.trayItem && root.trayItem.hasMenu) trayMenu.open();
            } else {
                root.focusRequested(root.app.windowId);
            }
        }
    }
}
