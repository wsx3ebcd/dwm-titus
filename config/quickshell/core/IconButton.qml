import QtQuick
import qs.core

// Small square icon button. Same look as CloseButton and the menu back button.
Rectangle {
    id: root

    property string icon: ""
    property string accessibleDescription: ""
    signal clicked

    implicitWidth: Theme.closeButtonSize - Theme.listSpacing
    implicitHeight: Theme.closeButtonSize - Theme.listSpacing
    radius: Theme.controlRadius
    color: iconMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
    border.color: iconMouse.containsMouse ? Theme.controlHoverBorder : Theme.controlNormalBorder
    border.width: Theme.controlBorderWidth
    Accessible.role: Accessible.Button
    Accessible.description: root.accessibleDescription

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: iconMouse.containsMouse ? Theme.controlHoverText : Theme.menuMutedText
        font.family: Theme.iconFontFamily
        font.pixelSize: Theme.panelFontSize
    }

    MouseArea {
        id: iconMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
