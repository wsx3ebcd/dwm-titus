import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    required property string title
    property bool showBack: false
    property real titleLetterSpacing: 1

    signal backRequested
    signal closeRequested

    implicitHeight: Theme.menuHeaderHeight
    spacing: Theme.spacingLg

    Rectangle {
        visible: root.showBack
        Layout.preferredWidth: Theme.closeButtonSize - Theme.listSpacing
        Layout.preferredHeight: Theme.closeButtonSize - Theme.listSpacing
        radius: Theme.controlRadius
        color: backMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
        border.color: backMouse.containsMouse ? Theme.controlHoverBorder : Theme.controlNormalBorder
        border.width: Theme.controlBorderWidth

        Text {
            anchors.centerIn: parent
            text: "\uf053"
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.panelFontSize
            color: backMouse.containsMouse ? Theme.controlHoverText : Theme.menuMutedText
        }

        MouseArea {
            id: backMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.backRequested()
        }
    }

    UiText {
        Layout.fillWidth: true
        text: root.title
        color: Theme.menuText
        font.letterSpacing: root.titleLetterSpacing
        elide: Text.ElideRight
    }

    CloseButton {
        onClicked: root.closeRequested()
    }
}
