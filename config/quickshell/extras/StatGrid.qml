import QtQuick
import QtQuick.Layouts
import qs.core

// Two-column label/value grid. `rows`: [{ label, value }].
GridLayout {
    id: root

    property var rows: []

    Layout.fillWidth: true
    columns: 2
    columnSpacing: Theme.sectionSpacing
    rowSpacing: Theme.spacingSm

    Repeater {
        model: root.rows

        delegate: RowLayout {
            id: statRow

            required property var modelData

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: Theme.rowSpacing

            Text {
                text: statRow.modelData.label
                color: Theme.menuMutedText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
            }

            Text {
                Layout.fillWidth: true
                text: statRow.modelData.value
                color: Theme.textStrong
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
            }
        }
    }
}
