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

    UiText {
        visible: root.showBack
        text: "\uf053  Back"
        font.family: Theme.iconFontFamily
        color: backMouse.containsMouse ? Theme.menuActionText : Theme.menuMutedText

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
