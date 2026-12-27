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

    Timer {
        id: delayTimer
        interval: 200
        repeat: false
        onTriggered: screenshotProcess.running = true
    }

    Process {
        id: screenshotProcess
        // Wrapper: lower the panel, run maim, raise the panel
        command: ["bash", "-c", "wmctrl -r quickshell -b remove,above; sleep 0.1; dwm-screenshot clip; wmctrl -r quickshell -b add,above"]
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: delayTimer.start()
    }
}
