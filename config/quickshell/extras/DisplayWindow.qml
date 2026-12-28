import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core

pragma ComponentBehavior: Bound

// Brightness, night light and the connected screens. Nothing runs while closed.
// One read when the panel opens; brightnessctl and xrandr only run on a change.
// shortcut: night light is not restored after a restart of the shell, persist it if wanted.
ClickAwayPopup {
    id: root

    required property var panelWindow
    property bool open: false

    property bool hasBacklight: false
    property int brightness: 50
    property string nightTool: ""
    property bool nightOn: false
    property int warmth: 4500
    property var screens: []
    property int pendingBrightness: -1
    property string note: ""

    function toggle() { open = !open; }
    function close() { open = false; }

    function parseInfo(text) {
        const screens = [];
        let current = null;
        let tool = "";
        root.hasBacklight = false;
        for (const line of text.split("\n")) {
            if (line.indexOf("bl=") === 0) {
                const f = line.slice(3).split(",");
                if (f.length >= 5) {
                    root.hasBacklight = true;
                    root.brightness = parseInt(f[3]);
                }
            } else if (line.indexOf("tool=") === 0) {
                tool = line.slice(5);
            } else if (line.indexOf(" connected") > 0) {
                const mode = line.match(/(\d+x\d+)\+/);
                current = { "name": line.split(" ")[0], "mode": mode ? mode[1] : "off", "gamma": "1.0:1.0:1.0" };
                screens.push(current);
            } else if (line.indexOf("Gamma:") >= 0 && current) {
                current.gamma = line.split("Gamma:")[1].trim();
            }
        }
        root.nightTool = tool;
        root.screens = screens;
        root.nightOn = screens.some(screen => screen.gamma !== "1.0:1.0:1.0");
    }

    function setBrightness(percent) {
        root.brightness = percent;
        if (brightnessProcess.running) {
            root.pendingBrightness = percent;
            return;
        }
        brightnessProcess.command = ["brightnessctl", "-q", "set", Math.max(1, percent) + "%"];
        brightnessProcess.running = true;
    }

    // Colour temperature to per-channel xrandr gamma (Tanner Helland's approximation).
    function gammaFor(kelvin) {
        const t = kelvin / 100;
        const r = 255;
        const g = t <= 66 ? 99.47 * Math.log(t) - 161.12 : 288.12 * Math.pow(t - 60, -0.0755);
        const b = t >= 66 ? 255 : t <= 19 ? 0 : 138.52 * Math.log(t - 10) - 305.04;
        const clamp = c => Math.max(0.3, Math.min(1, c / 255)).toFixed(2);
        return clamp(r) + ":" + clamp(g) + ":" + clamp(b);
    }

    function applyNight() {
        if (nightProcess.running) return;
        let command;
        if (root.nightTool === "redshift" || root.nightTool === "gammastep") {
            command = root.nightOn ? [root.nightTool, "-P", "-O", String(root.warmth)] : [root.nightTool, "-x"];
        } else {
            command = ["xrandr"];
            const gamma = root.nightOn ? root.gammaFor(root.warmth) : "1.0:1.0:1.0";
            for (const screen of root.screens) command.push("--output", screen.name, "--gamma", gamma);
        }
        nightProcess.command = command;
        nightProcess.running = true;
    }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(380), panelWindow.width) : 380
    popupHeight: card.wantedHeight
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: root.close()
    onVisibleChanged: if (visible && !infoProcess.running) infoProcess.running = true

    Process {
        id: infoProcess

        command: ["sh", "-c", [
            'command -v brightnessctl >/dev/null 2>&1 && echo "bl=$(brightnessctl -m 2>/dev/null | head -n1)"',
            'if command -v redshift >/dev/null 2>&1; then echo tool=redshift',
            'elif command -v gammastep >/dev/null 2>&1; then echo tool=gammastep',
            'elif command -v xrandr >/dev/null 2>&1; then echo tool=xrandr; fi',
            'command -v xrandr >/dev/null 2>&1 && xrandr --verbose 2>/dev/null | grep -E " connected|Gamma:"',
            'exit 0'
        ].join("\n")]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseInfo(this.text) }
    }

    Process {
        id: brightnessProcess

        running: false
        stderr: StdioCollector {
            onStreamFinished: root.note = this.text.trim().length > 0
                ? this.text.trim() + " (user needs the video group)" : ""
        }
        onExited: {
            if (root.pendingBrightness >= 0) {
                const next = root.pendingBrightness;
                root.pendingBrightness = -1;
                root.setBrightness(next);
            }
        }
    }

    Process {
        id: nightProcess

        running: false
    }

    ExtraCard {
        id: card

        anchors.fill: parent
        onEscapePressed: root.close()

        ExtraHeader {
            icon: String.fromCodePoint(0xF00E0)
            title: "Display"
            subtitle: root.screens.length + (root.screens.length === 1 ? " screen" : " screens")
        }

        SectionLabel { visible: root.hasBacklight; label: "Brightness" }

        RowLayout {
            Layout.fillWidth: true
            visible: root.hasBacklight
            spacing: Theme.rowSpacing

            PanelSlider {
                Layout.fillWidth: true
                value: root.brightness
                minimum: 1
                maximum: 100
                step: 5
                onValueMoved: value => root.setBrightness(Math.round(value))
            }

            Text {
                Layout.preferredWidth: Theme.scaledSize(40)
                text: root.brightness + "%"
                color: Theme.textStrong
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                horizontalAlignment: Text.AlignRight
            }
        }

        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.note
            color: Theme.warning
            font.family: Theme.fontFamily
            font.pixelSize: Theme.smallFontSize
            wrapMode: Text.WordWrap
        }

        PanelSeparator { visible: root.hasBacklight && root.nightTool.length > 0 }

        RowLayout {
            Layout.fillWidth: true
            visible: root.nightTool.length > 0
            spacing: Theme.rowSpacing

            SectionLabel { label: "Night light" }

            PanelToggleSwitch {
                checked: root.nightOn
                busy: nightProcess.running
                accessibleName: "Night light"
                onToggled: {
                    root.nightOn = !root.nightOn;
                    root.applyNight();
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.nightTool.length > 0
            spacing: Theme.rowSpacing

            PanelSlider {
                Layout.fillWidth: true
                // Left is warm, right is cool.
                value: root.warmth
                minimum: 2500
                maximum: 6500
                step: 250
                enabled: root.nightOn
                onValueCommitted: value => {
                    root.warmth = Math.round(value / 100) * 100;
                    root.applyNight();
                }
            }

            Text {
                Layout.preferredWidth: Theme.scaledSize(52)
                text: root.warmth + " K"
                color: root.nightOn ? Theme.textStrong : Theme.menuMutedText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                horizontalAlignment: Text.AlignRight
            }
        }

        PanelSeparator { visible: root.screens.length > 0 }

        SectionLabel { visible: root.screens.length > 0; label: "Screens" }

        StatGrid {
            visible: root.screens.length > 0
            rows: root.screens.map(screen => ({ "label": screen.name, "value": screen.mode }))
        }
    }
}
