import QtQuick
import QtQuick.Layouts
import qs.core

// RustDesk panel: ID, connection state, who and since when, Copy ID, Disconnect.
// All state comes from RustDeskModel (event-driven); nothing runs here.
ClickAwayPopup {
    id: root

    required property var model
    required property var panelWindow
    property bool open: false

    function toggle() { open = !open; }
    function close() { open = false; }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(400), panelWindow.width) : 400
    popupHeight: card.wantedHeight
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: root.close()

    ExtraCard {
        id: card

        anchors.fill: parent
        onEscapePressed: root.close()

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.rowSpacing

            RustDeskLogo {
                size: Theme.scaledSize(28)
                color: root.model.connected ? Theme.accent : Theme.textStrong
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.compactSpacing

                Text {
                    text: "RustDesk"
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.titleFontSize
                    font.bold: true
                }

                Text {
                    text: root.model.connected ? "CONNECTED" : "IDLE"
                    color: root.model.connected ? Theme.accent : Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontCaptionSize
                    font.bold: true
                    font.letterSpacing: Theme.panelMetaLetterSpacing
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.compactSpacing

            Text {
                text: "ID"
                color: Theme.menuMutedText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaptionSize
                font.bold: true
                font.letterSpacing: Theme.panelMetaLetterSpacing
            }

            Text {
                text: root.model.rustdeskId.length > 0 ? root.model.rustdeskId : "..."
                color: Theme.textStrong
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBodySize
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.model.connected
            spacing: Theme.compactSpacing

            Text {
                text: "CONNECTED USER"
                color: Theme.menuMutedText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaptionSize
                font.bold: true
                font.letterSpacing: Theme.panelMetaLetterSpacing
            }

            Text {
                Layout.fillWidth: true
                text: root.model.remoteUser + (root.model.connectedSince.length > 0
                    ? "  since " + root.model.connectedSince : "")
                color: Theme.textStrong
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBodySize
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.rowSpacing

            ChoiceButton {
                label: "Copy ID"
                onClicked: root.model.copyId()
            }

            ChoiceButton {
                label: "Disconnect"
                enabled: root.model.connected
                onClicked: root.model.disconnect()
            }
        }
    }
}
