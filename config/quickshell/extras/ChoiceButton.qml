import QtQuick
import QtQuick.Layouts
import qs.core

// Flat selectable button, same look as the DNS provider buttons.
Rectangle {
    id: root

    property string label: ""
    property bool selected: false
    signal clicked

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: Theme.scaledSize(34)
    radius: Theme.controlRadius
    opacity: enabled ? 1 : 0.5
    color: selected ? Theme.controlSelectedFill : mouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
    border.color: selected ? Theme.controlSelectedBorder : mouse.containsMouse ? Theme.controlHoverBorder : Theme.controlNormalBorder
    border.width: Theme.controlBorderWidth

    Text {
        anchors.centerIn: parent
        text: root.label
        color: root.selected ? Theme.controlSelectedText : Theme.controlNormalText
        font.family: Theme.fontFamily
        font.pixelSize: Theme.smallFontSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
