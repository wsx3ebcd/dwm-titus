import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core

Rectangle {
    id: root

    required property var app
    required property bool active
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

    MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.focusRequested(root.app.windowId)
    }
}
