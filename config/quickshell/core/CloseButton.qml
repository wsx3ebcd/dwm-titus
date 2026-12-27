import QtQuick
import qs.core

Rectangle {
    id: root

    signal clicked

    implicitWidth: Theme.closeButtonSize - Theme.listSpacing
    implicitHeight: Theme.closeButtonSize - Theme.listSpacing
    radius: Theme.controlRadius
    color: closeMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
    border.color: closeMouse.containsMouse ? Theme.controlHoverBorder : Theme.controlNormalBorder
    border.width: Theme.controlBorderWidth

    Text {
        anchors.centerIn: parent
        text: "\uf00d"
        color: closeMouse.containsMouse ? Theme.controlHoverText : Theme.menuMutedText
        font.family: Theme.iconFontFamily
        font.pixelSize: Theme.panelFontSize
    }

    MouseArea {
        id: closeMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
