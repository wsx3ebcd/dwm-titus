import QtQuick
import QtQuick.Layouts
import qs.core

// Icon, title and a small uppercase status line. Extra items go in `trailing`.
RowLayout {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property color iconColor: Theme.textStrong
    default property alias trailing: trailingRow.data

    Layout.fillWidth: true
    spacing: Theme.rowSpacing

    Text {
        text: root.icon
        color: root.iconColor
        font.family: Theme.iconFontFamily
        font.pixelSize: Theme.scaledSize(28)
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.compactSpacing

        Text {
            Layout.fillWidth: true
            text: root.title
            color: Theme.textStrong
            font.family: Theme.fontFamily
            font.pixelSize: Theme.titleFontSize
            font.bold: true
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.subtitle.toUpperCase()
            color: Theme.menuMutedText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontCaptionSize
            font.bold: true
            font.letterSpacing: Theme.panelMetaLetterSpacing
            elide: Text.ElideRight
        }
    }

    RowLayout {
        id: trailingRow

        spacing: Theme.rowSpacing
    }
}
