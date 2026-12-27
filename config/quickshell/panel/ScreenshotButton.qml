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
        text: "󰆐"
        color: Theme.textStrong
        font.pixelSize: Theme.scaledFontSize(14 * 1.1, 8)
    }

    // Small delay so the panel hover clears before maim starts
    Timer {
        id: delayTimer
        interval: 150
        repeat: false
        onTriggered: screenshotProcess.running = true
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
        onClicked: delayTimer.start()
    }
}
