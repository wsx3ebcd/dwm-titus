import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.core

pragma ComponentBehavior: Bound

// Battery details. Values come from UPower (event driven, no polling). The only
// process is one read of cycle count and charge thresholds when the panel opens.
ClickAwayPopup {
    id: root

    required property var panelWindow
    property bool open: false

    readonly property var batteries: UPower.devices.values
        .filter(device => device.isLaptopBattery)
        .sort((a, b) => a.nativePath < b.nativePath ? -1 : 1)
    property var sysfs: ({})
    property string profile: ""
    property string note: ""

    readonly property var profileChoices: [
        { "id": "power-saver", "label": "Saver" },
        { "id": "balanced", "label": "Balanced" },
        { "id": "performance", "label": "Performance" }
    ]

    function toggle() { open = !open; }
    function close() { open = false; }

    function stateLabel(device) {
        const state = device.state;
        if (state === UPowerDeviceState.Charging) return "Charging";
        if (state === UPowerDeviceState.Discharging) return "Discharging";
        if (state === UPowerDeviceState.FullyCharged) return "Full";
        if (state === UPowerDeviceState.Empty) return "Empty";
        return "Idle";
    }

    function fmtTime(seconds) {
        if (!seconds || seconds <= 0) return "--";
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + " h " + (minutes % 60) + " min";
    }

    function timeText(device) {
        if (device.state === UPowerDeviceState.Charging) return fmtTime(device.timeToFull) + " to full";
        if (device.state === UPowerDeviceState.Discharging) return fmtTime(device.timeToEmpty) + " left";
        return "--";
    }

    function extra(device) {
        return sysfs[device.nativePath] || { "cycles": "--", "start": "--", "end": "--", "writable": false };
    }

    function setEnd(device, value) {
        root.note = "";
        actionProcess.command = ["sh", "-c",
            'echo "$1" > "/sys/class/power_supply/$2/charge_control_end_threshold"', "dwm-battery-end", String(value), device.nativePath];
        actionProcess.running = true;
    }

    function setProfile(id) {
        actionProcess.command = ["powerprofilesctl", "set", id];
        actionProcess.running = true;
    }

    function parseSysfs(text) {
        const result = {};
        for (const line of text.split("\n")) {
            const parts = line.trim().split(" ");
            if (parts.length < 5) continue;
            result[parts[0]] = { "cycles": parts[1], "start": parts[2], "end": parts[3], "writable": parts[4] === "1" };
        }
        root.sysfs = result;
    }

    function parseProfile(text) {
        root.profile = text.trim();
    }

    function readAll() {
        if (!sysfsProcess.running) sysfsProcess.running = true;
        if (!profileProcess.running) profileProcess.running = true;
    }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(400), panelWindow.width) : 400
    popupHeight: card.wantedHeight
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: root.close()
    onVisibleChanged: if (visible) readAll()

    Process {
        id: sysfsProcess

        command: ["sh", "-c", [
            'for d in /sys/class/power_supply/BAT*; do [ -d "$d" ] || continue',
            '  r() { cat "$d/$1" 2>/dev/null || echo --; }',
            '  w=0; [ -w "$d/charge_control_end_threshold" ] && w=1',
            '  echo "$(basename "$d") $(r cycle_count) $(r charge_control_start_threshold) $(r charge_control_end_threshold) $w"',
            'done'
        ].join("\n")]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseSysfs(this.text) }
    }

    // Empty answer = power-profiles-daemon is not installed, so the switch is hidden.
    Process {
        id: profileProcess

        command: ["sh", "-c", "command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl get 2>/dev/null; exit 0"]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseProfile(this.text) }
    }

    Process {
        id: actionProcess

        running: false
        stderr: StdioCollector { onStreamFinished: root.note = this.text.trim() }
        onExited: root.readAll()
    }

    ExtraCard {
        id: card

        anchors.fill: parent
        onEscapePressed: root.close()

        ExtraHeader {
            icon: UPower.onBattery ? String.fromCodePoint(0xF0079) : String.fromCodePoint(0xF140B)
            title: UPower.onBattery ? "On battery" : "Plugged in"
            subtitle: root.batteries.length > 1 ? root.batteries.length + " batteries" : "Battery"
        }

        Repeater {
            model: root.batteries

            delegate: ColumnLayout {
                id: battery

                required property var modelData
                readonly property var info: root.extra(modelData)

                Layout.fillWidth: true
                spacing: Theme.spacingSm

                SectionLabel { label: battery.modelData.nativePath }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaledSize(8)
                    radius: height / 2
                    color: Theme.controlNormalFill
                    border.color: Theme.controlNormalBorder
                    border.width: Theme.controlBorderWidth

                    Rectangle {
                        width: Math.round(parent.width * Math.max(0, Math.min(1, battery.modelData.percentage)))
                        height: parent.height
                        radius: parent.radius
                        color: battery.modelData.percentage <= 0.15 ? Theme.danger
                            : battery.modelData.percentage <= 0.3 ? Theme.warning : Theme.accent
                    }
                }

                StatGrid {
                    rows: [
                        { "label": "Charge", "value": Math.round(battery.modelData.percentage * 100) + "%" },
                        { "label": "State", "value": root.stateLabel(battery.modelData) },
                        { "label": "Health", "value": battery.modelData.healthSupported ? Math.round(battery.modelData.healthPercentage) + "%" : "--" },
                        { "label": "Cycles", "value": battery.info.cycles },
                        { "label": "Power", "value": battery.modelData.changeRate > 0.05 ? battery.modelData.changeRate.toFixed(1) + " W" : "--" },
                        { "label": "Time", "value": root.timeText(battery.modelData) },
                        { "label": "Charge from", "value": battery.info.start === "--" ? "--" : battery.info.start + "%" },
                        { "label": "Charge to", "value": battery.info.end === "--" ? "--" : battery.info.end + "%" }
                    ]
                }

                // Editing the stop threshold needs root; only shown when the file is writable.
                RowLayout {
                    Layout.fillWidth: true
                    visible: battery.info.writable
                    spacing: Theme.rowSpacing

                    Repeater {
                        model: [60, 80, 100]

                        delegate: ChoiceButton {
                            required property int modelData

                            label: "Stop at " + modelData + "%"
                            selected: battery.info.end === String(modelData)
                            onClicked: root.setEnd(battery.modelData, modelData)
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.batteries.length === 0
            text: "No battery found"
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.smallFontSize
        }

        PanelSeparator { visible: root.profile.length > 0 }

        SectionLabel { visible: root.profile.length > 0; label: "Power profile" }

        RowLayout {
            Layout.fillWidth: true
            visible: root.profile.length > 0
            spacing: Theme.rowSpacing

            Repeater {
                model: root.profileChoices

                delegate: ChoiceButton {
                    required property var modelData

                    label: modelData.label
                    selected: root.profile === modelData.id
                    enabled: !actionProcess.running
                    onClicked: root.setProfile(modelData.id)
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.note
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.smallFontSize
            wrapMode: Text.WordWrap
        }
    }
}
