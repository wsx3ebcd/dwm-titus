import QtQuick
import QtQuick.Layouts
import qs.core

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root

    required property var bluetoothModel
    required property var panelWindow

    readonly property int cardWidth: Theme.scaledSize(400)
    readonly property int maxCardHeight: panelWindow && panelWindow.screen
        ? panelWindow.screen.height - Theme.panelHeight - Theme.scaledSize(24) : Theme.scaledSize(640)

    // Nerd Font glyphs from code points so the file stays ASCII.
    readonly property string iconBluetooth: String.fromCodePoint(0xF00AF)
    readonly property string iconBluetoothOff: String.fromCodePoint(0xF00B2)
    readonly property string iconScan: String.fromCodePoint(0xF0450)
    readonly property string iconHeadset: String.fromCodePoint(0xF02CB)
    readonly property string iconMouse: String.fromCodePoint(0xF037D)
    readonly property string iconKeyboard: String.fromCodePoint(0xF030C)
    readonly property string iconPhone: String.fromCodePoint(0xF011C)
    readonly property string iconGamepad: String.fromCodePoint(0xF0297)
    readonly property string iconSpeaker: String.fromCodePoint(0xF04C3)
    readonly property string iconGeneric: String.fromCodePoint(0xF00AF)

    readonly property var model_: bluetoothModel
    readonly property string stateLabel: !model_.available ? "UNAVAILABLE"
        : !model_.powered ? "OFF" : model_.scanning ? "SCANNING" : "ON"
    readonly property var connectedDevices: model_.devices.filter(d => d.connected)
    readonly property var pairedDevices: model_.devices.filter(d => d.paired && !d.connected)
    readonly property var availableDevices: model_.devices.filter(d => !d.paired)
    property bool availableOpen: true

    function iconFor(kind) {
        if (kind.indexOf("headset") >= 0 || kind.indexOf("headphone") >= 0) return iconHeadset;
        if (kind.indexOf("mouse") >= 0) return iconMouse;
        if (kind.indexOf("keyboard") >= 0) return iconKeyboard;
        if (kind.indexOf("phone") >= 0) return iconPhone;
        if (kind.indexOf("gaming") >= 0) return iconGamepad;
        if (kind.indexOf("audio") >= 0 || kind.indexOf("speaker") >= 0) return iconSpeaker;
        return iconGeneric;
    }

    visible: panelWindow !== null && panelWindow.screen !== null && bluetoothModel.visible
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(cardWidth, panelWindow.width) : cardWidth
    popupHeight: Math.min(maxCardHeight, content.implicitHeight + Theme.popupPadding * 2)
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: bluetoothModel.close()

    onVisibleChanged: if (!visible) root.bluetoothModel.close()

    component DeviceRow: Rectangle {
        id: row

        required property var device
        property string hint: ""
        signal activated

        Layout.fillWidth: true
        implicitHeight: Theme.scaledSize(48)
        radius: Theme.controlRadius
        color: rowMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
        opacity: root.model_.busy ? 0.6 : 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.rowSpacing
            anchors.rightMargin: Theme.rowSpacing
            spacing: Theme.rowSpacing

            Text {
                text: root.iconFor(row.device.icon)
                color: row.device.connected ? Theme.accent : Theme.textStrong
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.scaledSize(18)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.compactSpacing

                Text {
                    Layout.fillWidth: true
                    text: row.device.name.length > 0 ? row.device.name : row.device.address
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.panelFontSize
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: row.device.connecting ? "Connecting..." : row.hint
                    color: Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                    elide: Text.ElideRight
                }
            }

            Text {
                visible: row.device.battery >= 0
                text: row.device.battery + "%"
                color: row.device.battery <= 15 ? Theme.warning : Theme.menuMutedText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
            }
        }

        MouseArea {
            id: rowMouse

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.model_.actionsAvailable && !root.model_.busy
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: row.activated()
        }
    }

    ShellSurface {
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                root.bluetoothModel.close();
                event.accepted = true;
            }
        }

        Flickable {
            anchors.fill: parent
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content

                width: parent.width
                spacing: Theme.popupSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.sectionSpacing

                    Text {
                        text: root.model_.powered ? root.iconBluetooth : root.iconBluetoothOff
                        color: root.model_.powered ? Theme.accent : Theme.menuMutedText
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.panelHeroIconSize
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.compactSpacing

                        Text {
                            Layout.fillWidth: true
                            text: root.model_.adapterName
                            color: Theme.textStrong
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontTitleSize
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.stateLabel
                            color: Theme.menuMutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontCaptionSize
                            font.bold: true
                            font.letterSpacing: Theme.panelMetaLetterSpacing
                        }
                    }

                    IconButton {
                        visible: root.model_.powered
                        icon: root.iconScan
                        accessibleDescription: root.model_.scanning ? "Stop scanning" : "Scan for devices"
                        onClicked: {
                            root.availableOpen = true;
                            root.model_.refresh(true);
                        }
                    }

                    PanelToggleSwitch {
                        checked: root.model_.powered
                        busy: root.model_.busy
                        enabled: root.model_.available && root.model_.actionsAvailable
                        accessibleName: "Bluetooth power"
                        accessibleDescription: "Turn the Bluetooth adapter on or off"
                        onToggled: root.model_.action("bluetooth-power", [checked ? "off" : "on"])
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.model_.message.length > 0
                    text: root.model_.message
                    color: Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                    elide: Text.ElideRight
                }

                PanelSeparator {}

                SectionLabel { label: "Connected" }

                Repeater {
                    model: root.connectedDevices

                    delegate: DeviceRow {
                        required property var modelData
                        device: modelData
                        hint: "Click to disconnect"
                        onActivated: root.model_.action("bluetooth-disconnect", [modelData.address])
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.connectedDevices.length === 0
                    text: root.model_.powered ? "No connected devices" : "Bluetooth is off"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                }

                PanelSeparator {}

                SectionLabel { label: "Paired" }

                Repeater {
                    model: root.pairedDevices

                    delegate: DeviceRow {
                        required property var modelData
                        device: modelData
                        hint: "Click to connect"
                        onActivated: root.model_.action("bluetooth-connect", [modelData.address])
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.pairedDevices.length === 0
                    text: "No other paired devices"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                }

                PanelSeparator { visible: root.model_.scanning }

                SectionLabel {
                    visible: root.model_.scanning
                    label: (root.availableOpen ? "v " : "> ") + "Available (" + root.availableDevices.length + ")"

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.availableOpen = !root.availableOpen
                    }
                }

                Repeater {
                    model: root.model_.scanning && root.availableOpen ? root.availableDevices : []

                    delegate: DeviceRow {
                        required property var modelData
                        device: modelData
                        hint: "Click to pair and connect"
                        onActivated: root.model_.action("bluetooth-pair", [modelData.address])
                    }
                }
            }
        }
    }
}
