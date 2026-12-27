import QtQuick
import qs.core

BorderSurface {
    id: root

    default property alias content: body.data
    property alias contentItem: body
    property int margin: Theme.popupPadding

    // Fade+scale on open: 0 -> 1 over 180ms. The popup window hides at once, so
    // there is no close animation. shortcut: add one if popups get a hide delay.
    property real shown: 1

    color: Theme.popupBackground
    radius: Theme.popupRadius
    borderSpec: Border.flat(Theme.popupBorder, Theme.controlBorderWidth)
    // Off by default: popup viewports clip, so an outer shadow would not show.
    // Set to Shadow.spec(0.25, 16, 4) on a surface that is not clipped.
    shadowSpec: null

    opacity: shown
    scale: 0.97 + 0.03 * shown

    NumberAnimation {
        id: openAnimation

        target: root
        property: "shown"
        from: 0
        to: 1
        duration: 180
        easing.type: Easing.OutCubic
    }

    onVisibleChanged: {
        if (visible) openAnimation.restart();
        else { openAnimation.stop(); shown = 1; }
    }
    Component.onCompleted: if (visible) openAnimation.restart()

    PillShadow { cornerRadius: root.radius }

    Item {
        id: body

        anchors.fill: parent
        anchors.margins: root.margin
    }
}
