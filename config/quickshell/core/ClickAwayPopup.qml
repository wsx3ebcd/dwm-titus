import QtQuick
import Quickshell
import qs.core

PopupWindow {
    id: root

    default property alias popupContent: popupHost.data
    required property var targetWindow
    property int popupX: 0
    property int popupY: Theme.panelHeight
    property int popupWidth: 320
    property int popupHeight: 320

    signal dismissed

    color: Theme.transparent
    grabFocus: true
    implicitWidth: targetWindow ? targetWindow.width : 0
    // Keep the transparent click-away surface below the panel so compositors
    // cannot blur the bar through this popup. Content coordinates stay panel-relative.
    readonly property int panelOffset: targetWindow ? targetWindow.height : 0
    implicitHeight: targetWindow && targetWindow.screen ? Math.max(0, targetWindow.screen.height - panelOffset) : 0

    anchor {
        window: targetWindow
        rect.x: 0
        rect.y: root.panelOffset
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

    Flickable {
        id: viewport
        objectName: "popupViewport"

        // Outer margin, not padding: the gap sits outside the border. Size and
        // place the card on a 4px grid so its 1px border lands on whole screen
        // pixels at 1x, 1.25x, 1.5x and 2x scale (X11 at 120 DPI is 1.25x).
        readonly property int grid: 4
        readonly property int sideMargin: 4
        readonly property int topMargin: Math.ceil((root.panelOffset + Theme.spacingXxs) / grid) * grid - root.panelOffset
        x: Math.floor(Math.max(sideMargin, Math.min(root.popupX, root.width - width - sideMargin)) / grid) * grid
        y: Math.max(topMargin, Math.min(root.popupY - root.panelOffset + topMargin, root.height - height - topMargin))
        width: Math.floor(Math.min(root.popupWidth, root.width - sideMargin * 2) / grid) * grid
        height: Math.ceil(Math.min(root.popupHeight, root.height - topMargin * 2) / grid) * grid
        contentWidth: width
        contentHeight: Math.max(height, root.popupHeight)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.AutoFlickIfNeeded
        z: 1
        onVisibleChanged: if (visible) { contentX = 0; contentY = 0; }

        Item {
            id: popupHost

            width: viewport.width
            height: Math.max(viewport.height, root.popupHeight)
            opacity: 1.0

            MouseArea {
                anchors.fill: parent
            }
        }
    }
}
