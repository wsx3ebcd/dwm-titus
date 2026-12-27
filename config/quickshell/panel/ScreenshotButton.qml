import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core

PanelPill {
    id: root

    Layout.preferredWidth: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    hovered: pointer.containsMouse

    IconText {
        anchors.centerIn: parent
        // nf-md-scissors_cutting — a selection/snip icon
        text: "󰆐"
        color: Theme.textStrong
        font.pixelSize: Theme.scaledFontSize(14 * 1.1, 8)
    }

    Process {
        id: screenshotProcess
        command: ["dwm-screenshot", "clip"]
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: screenshotProcess.running = true
    }
}
