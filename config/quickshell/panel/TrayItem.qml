import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core

Rectangle {
    id: root

    required property var trayItem
    property var iconSources: Icons.trayIconSources(root.trayItem)
    property int iconSourceIndex: 0
    // Own hover state: containsMouse stays true after a press-drag-release outside the icon.
    property bool hot: false
    property bool dragging: false
    property bool lineLeft: false
    property bool lineRight: false
    property real pressX: 0
    property real pressY: 0
    property bool suppressClick: false

    signal dragMoved(real x, real y)
    signal dragDropped(real x, real y, bool inside)
    signal dragCanceled()

    function endDrag(inside, mouse) {
        if (!root.dragging) return;
        root.dragging = false;
        if (inside) {
            const p = trayMouse.mapToItem(root.parent, mouse.x, mouse.y);
            root.dragDropped(p.x, p.y, true);
        } else {
            root.dragCanceled();
        }
    }

    function openContextMenu() {
        if (root.trayItem && root.trayItem.hasMenu) {
            trayMenu.open();
        }
    }

    function handleClick(button) {
        if (button === Qt.LeftButton) {
            if (!root.trayItem.onlyMenu) {
                root.trayItem.activate();
            } else if (root.trayItem.hasMenu) {
                root.openContextMenu();
            }
        } else if (button === Qt.MiddleButton) {
            root.trayItem.secondaryActivate();
        }
    }

    onIconSourcesChanged: {
        iconSourceIndex = 0;
    }

    Layout.preferredWidth: Theme.trayItemSize
    Layout.preferredHeight: Theme.trayItemSize
    radius: Theme.smallRadius
    readonly property bool showHover: root.hot && !root.dragging
    opacity: root.dragging ? 0.5 : 1
    color: root.showHover ? Theme.controlHoverFill : Theme.transparent
    border.color: root.showHover ? Theme.controlHoverBorder : Theme.transparent
    border.width: root.showHover ? Theme.pillBorderWidth : 0

    // Drop sign: one thin accent line at the gap, drawn inside the spacing.
    Rectangle {
        visible: root.lineLeft
        x: -Theme.compactSpacing / 2 - width / 2
        y: 2
        width: 2
        height: parent.height - 4
        color: Theme.accent
    }

    Rectangle {
        visible: root.lineRight
        x: parent.width + Theme.compactSpacing / 2 - width / 2
        y: 2
        width: 2
        height: parent.height - 4
        color: Theme.accent
    }

    QsMenuAnchor {
        id: trayMenu

        menu: root.trayItem ? root.trayItem.menu : null
        anchor.item: root
    }

    IconImage {
        id: trayIcon

        anchors.centerIn: parent
        width: Theme.trayIconSize
        height: Theme.trayIconSize
        source: root.iconSources.length > root.iconSourceIndex ? root.iconSources[root.iconSourceIndex] : ""
        implicitSize: Theme.trayIconSize
        asynchronous: true
        mipmap: true
        visible: status === Image.Ready

        onStatusChanged: {
            if (status === Image.Error && root.iconSourceIndex < root.iconSources.length - 1) {
                root.iconSourceIndex += 1;
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !trayIcon.visible
        text: {
            const title = root.trayItem.tooltipTitle || root.trayItem.title || root.trayItem.id || "?";
            return title.length > 0 ? title.charAt(0).toUpperCase() : "?";
        }
        color: root.showHover ? Theme.controlHoverText : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.tinyFontSize
        font.bold: true
    }

    MouseArea {
        id: trayMouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onEntered: root.hot = true
        onExited: root.hot = false
        onCanceled: {
            root.hot = false;
            root.endDrag(false, null);
        }

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.openContextMenu();
                mouse.accepted = true;
                return;
            }
            root.pressX = mouse.x;
            root.pressY = mouse.y;
            if (mouse.button === Qt.LeftButton) forceActiveFocus();
        }

        onPositionChanged: mouse => {
            // mouse.buttons reads 0 here on X11 (seen live), so use the pressed state.
            if (!trayMouse.pressed) return;
            if (!root.dragging && Math.abs(mouse.x - root.pressX) > 6) {
                root.dragging = true;
            }
            if (root.dragging) {
                const p = trayMouse.mapToItem(root.parent, mouse.x, mouse.y);
                root.dragMoved(p.x, p.y);
            }
        }

        onReleased: mouse => {
            const inside = mouse.x >= 0 && mouse.x < width && mouse.y >= 0 && mouse.y < height;
            root.hot = inside;
            const wasDragging = root.dragging;
            const p = trayMouse.mapToItem(root.parent, mouse.x, mouse.y);
            // Drop counts when released within the bar row (y band around the icons).
            const nearRow = mouse.y > -root.height && mouse.y < root.height * 2;
            root.endDrag(nearRow, mouse);
            root.suppressClick = wasDragging;
        }

        onClicked: mouse => {
            if (root.suppressClick) {
                root.suppressClick = false;
                return;
            }
            if (mouse.button !== Qt.RightButton) {
                root.handleClick(mouse.button);
            }
        }

        Keys.onEscapePressed: root.endDrag(false, null)
    }
}
