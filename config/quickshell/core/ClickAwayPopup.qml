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
    // 4px grid: at 1x, 1.25x, 1.5x and 2x scale a multiple of 4 is a whole
    // screen pixel, so the card's 1px border is never split across two pixels.
    readonly property int grid: 4
    // The window starts just below the bar (the small top margin), on the grid.
    readonly property int windowTop: Math.ceil((panelOffset + Theme.spacingXxs) / grid) * grid
    implicitHeight: targetWindow && targetWindow.screen ? Math.max(0, targetWindow.screen.height - windowTop) : 0

    anchor {
        window: targetWindow
        rect.x: 0
        rect.y: root.windowTop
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
        // Side margin = the gap under the bar, measured in real screen pixels.
        readonly property real dpr: Theme.nativeScale
        readonly property real sideMargin: (Math.round(root.windowTop * dpr) - Math.round(root.panelOffset * dpr)) / dpr
        // dwm draws the focused window's 1px border on the last screen column,
        // which eats the right gap. One extra screen pixel there evens it out.
        readonly property real rightMargin: sideMargin + 1 / dpr
        function snap(v) { return Math.round(v * dpr) / dpr; }
        x: snap(Math.max(sideMargin, Math.min(root.popupX, root.width - width - rightMargin)))
        y: Math.floor(Math.max(0, Math.min(root.popupY - root.panelOffset, root.height - height)) / root.grid) * root.grid
        width: Math.floor(Math.min(root.popupWidth, root.width - sideMargin - rightMargin) * dpr) / dpr
        height: Math.floor(Math.min(Math.ceil(root.popupHeight / root.grid) * root.grid, root.height) / root.grid) * root.grid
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
