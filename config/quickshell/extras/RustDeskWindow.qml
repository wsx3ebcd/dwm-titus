import QtQuick
import QtQuick.Layouts
import qs.core

ClickAwayPopup {
    id: root

    required property var model
    required property var panelWindow
    property bool open: false

    function toggle() { open = !open; }
    function close() { open = false; }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(280, panelWindow.width) : 280
    popupHeight: contentLayout.implicitHeight + 32
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth - Theme.popupGapPx) : 0
    popupY: Theme.panelHeight + Theme.popupGapPx
    onDismissed: root.close()

    Rectangle {
        anchors.fill: parent
        color: Theme.bgStrong
        radius: 8
        border.width: 1
        border.color: Theme.popupBorder

        ColumnLayout {
            id: contentLayout
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Image {
                    source: "../assets/rustdesk-logo.svg"
                    sourceSize.width: 24
                    sourceSize.height: 24
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                }

                Text {
                    text: "RustDesk"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Theme.textStrong
                    Layout.fillWidth: true
                }

                Text {
                    text: root.model.connected ? "Connected" : "Idle"
                    font.pixelSize: 12
                    color: root.model.connected ? Theme.accent : Theme.text
                }
            }

            // ID section
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.border
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "Your ID"
                    font.pixelSize: 11
                    color: Theme.textWeak
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: root.model.rustdeskId !== "" ? root.model.rustdeskId : "Loading..."
                        font.pixelSize: 14
                        font.family: "monospace"
                        color: Theme.textStrong
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: 60
                        height: 24
                        radius: 4
                        color: copyIdMa.pressed ? Theme.bgWeak : (copyIdMa.containsMouse ? Theme.bg : "transparent")
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            anchors.centerIn: parent
                            text: "Copy"
                            font.pixelSize: 11
                            color: Theme.textStrong
                        }

                        MouseArea {
                            id: copyIdMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.model.copyId()
                        }
                    }
                }
            }

            // Connection info (only when connected)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: root.model.connected

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.border
                }

                Text {
                    text: "Remote User"
                    font.pixelSize: 11
                    color: Theme.textWeak
                }

                Text {
                    text: root.model.remoteUser
                    font.pixelSize: 14
                    color: Theme.textStrong
                }

                Text {
                    text: "Connected since " + root.model.connectedSince
                    font.pixelSize: 11
                    color: Theme.textWeak
                }
            }

            // Actions
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.border
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 4
                    color: disconnectMa.pressed ? Theme.bgWeak : (disconnectMa.containsMouse ? Theme.bg : "transparent")
                    border.width: 1
                    border.color: root.model.connected ? "#BF616A" : Theme.border
                    visible: root.model.connected

                    Text {
                        anchors.centerIn: parent
                        text: "Disconnect"
                        font.pixelSize: 12
                        color: "#BF616A"
                    }

                    MouseArea {
                        id: disconnectMa
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.model.connected
                        onClicked: root.model.disconnect()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 4
                    color: openMa.pressed ? Theme.accent : (openMa.containsMouse ? Theme.bg : "transparent")
                    border.width: 1
                    border.color: openMa.containsMouse ? Theme.accent : Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Open RustDesk"
                        font.pixelSize: 12
                        color: openMa.containsMouse ? Theme.accent : Theme.textStrong
                    }

                    MouseArea {
                        id: openMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.model.openRustDesk();
                            root.visible = false;
                        }
                    }
                }
            }
        }
    }
}
