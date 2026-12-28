import QtQuick
import QtQuick.Layouts
import qs.core

// Card body shared by the small info panels: a ShellSurface with one column.
// `wantedHeight` is what the popup should ask for.
Item {
    id: root

    default property alias rows: column.data
    property alias spacing: column.spacing
    readonly property real wantedHeight: column.implicitHeight + Theme.popupPadding * 2
    signal escapePressed

    ShellSurface {
        anchors.fill: parent
        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                root.escapePressed();
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: column

            anchors.fill: parent
            spacing: Theme.popupSpacing
        }
    }
}
