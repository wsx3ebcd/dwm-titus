import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core

pragma ComponentBehavior: Bound

// WireGuard, NetworkManager VPN and Tailscale. The list is read once at start and
// again after each NetworkManager change (the network model's `nmcli monitor`
// stream), debounced. No timer runs otherwise. `available` hides the bar pill.
ClickAwayPopup {
    id: root

    required property var panelWindow
    required property var networkModel
    property bool open: false

    property var vpns: []
    property bool tailscale: false
    property string tailscaleState: ""
    property string tailscaleIp: ""
    property string note: ""
    property bool again: false

    readonly property bool available: vpns.length > 0 || tailscale
    readonly property bool active: vpns.some(vpn => vpn.active) || tailscaleState === "Running"

    function toggle() { open = !open; }
    function close() { open = false; }

    function refresh() {
        if (listProcess.running) {
            root.again = true;
            return;
        }
        listProcess.running = true;
    }

    function parseList(text) {
        const vpns = [];
        let tailscale = false;
        for (const line of text.split("\n")) {
            const f = line.split("\t");
            if (f[0] === "nm" && f.length >= 6) {
                vpns.push({ "name": f[1], "type": f[2], "active": f[3] === "yes", "ip": f[5] });
            } else if (f[0] === "tailscale") {
                tailscale = true;
            }
        }
        root.vpns = vpns;
        root.tailscale = tailscale;
        if (tailscale) {
            if (!tailscaleProcess.running) tailscaleProcess.running = true;
        } else {
            root.tailscaleState = "";
            root.tailscaleIp = "";
        }
    }

    function parseTailscale(text) {
        try {
            const status = JSON.parse(text);
            root.tailscaleState = status.BackendState || "";
            const ips = status.Self && status.Self.TailscaleIPs ? status.Self.TailscaleIPs : [];
            root.tailscaleIp = ips.length > 0 ? ips[0] : "";
        } catch (error) {
            root.tailscaleState = "Stopped";
            root.tailscaleIp = "";
        }
    }

    function toggleVpn(vpn) {
        if (actionProcess.running) return;
        root.note = "";
        actionProcess.command = ["nmcli", "connection", vpn.active ? "down" : "up", "id", vpn.name];
        actionProcess.running = true;
    }

    function toggleTailscale() {
        if (actionProcess.running) return;
        root.note = "";
        actionProcess.command = ["tailscale", root.tailscaleState === "Running" ? "down" : "up"];
        actionProcess.running = true;
    }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(400), panelWindow.width) : 400
    popupHeight: card.wantedHeight
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: root.close()
    onVisibleChanged: if (visible) root.refresh()
    Component.onCompleted: root.refresh()

    Connections {
        target: root.networkModel

        function onConnectionsChanged() { debounce.restart(); }
    }

    Timer {
        id: debounce

        interval: 500
        onTriggered: root.refresh()
    }

    Process {
        id: listProcess

        command: ["sh", "-c", [
            'command -v nmcli >/dev/null 2>&1 && nmcli -t -f NAME,TYPE,ACTIVE,DEVICE connection show 2>/dev/null | while IFS= read -r l; do',
            '  dev=${l##*:}; rest=${l%:*}; act=${rest##*:}; rest=${rest%:*}; type=${rest##*:}; name=${rest%:*}',
            '  case "$type" in vpn|wireguard)',
            '    ip=""; [ "$act" = yes ] && [ -n "$dev" ] && ip=$(nmcli -g IP4.ADDRESS device show "$dev" 2>/dev/null | head -n1)',
            '    printf "nm\\t%s\\t%s\\t%s\\t%s\\t%s\\n" "$(printf "%s" "$name" | sed \'s/\\\\:/:/g\')" "$type" "$act" "$dev" "$ip";;',
            '  esac',
            'done',
            'command -v tailscale >/dev/null 2>&1 && printf "tailscale\\n"',
            'exit 0'
        ].join("\n")]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseList(this.text) }
        onRunningChanged: {
            if (!running && root.again) {
                root.again = false;
                root.refresh();
            }
        }
    }

    Process {
        id: tailscaleProcess

        command: ["tailscale", "status", "--json"]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseTailscale(this.text) }
    }

    Process {
        id: actionProcess

        running: false
        stderr: StdioCollector { onStreamFinished: root.note = this.text.trim() }
        onExited: root.refresh()
    }

    ExtraCard {
        id: card

        anchors.fill: parent
        onEscapePressed: root.close()

        ExtraHeader {
            icon: String.fromCodePoint(0xF0582)
            iconColor: root.active ? Theme.accent : Theme.textStrong
            title: "VPN"
            subtitle: root.active ? "Connected" : "Off"
        }

        Repeater {
            model: root.vpns

            delegate: RowLayout {
                id: vpnRow

                required property var modelData

                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.compactSpacing

                    Text {
                        Layout.fillWidth: true
                        text: vpnRow.modelData.name
                        color: Theme.textStrong
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontBodySize
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (vpnRow.modelData.type === "wireguard" ? "WIREGUARD" : "VPN")
                            + (vpnRow.modelData.ip.length > 0 ? "  " + vpnRow.modelData.ip : "")
                        color: Theme.menuMutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontCaptionSize
                        font.bold: true
                        font.letterSpacing: Theme.panelMetaLetterSpacing
                        elide: Text.ElideRight
                    }
                }

                PanelToggleSwitch {
                    checked: vpnRow.modelData.active
                    busy: actionProcess.running
                    accessibleName: vpnRow.modelData.name
                    onToggled: root.toggleVpn(vpnRow.modelData)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.tailscale
            spacing: Theme.rowSpacing

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.compactSpacing

                Text {
                    text: "Tailscale"
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBodySize
                }

                Text {
                    Layout.fillWidth: true
                    text: "TAILSCALE" + (root.tailscaleIp.length > 0 ? "  " + root.tailscaleIp : "")
                    color: Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontCaptionSize
                    font.bold: true
                    font.letterSpacing: Theme.panelMetaLetterSpacing
                    elide: Text.ElideRight
                }
            }

            PanelToggleSwitch {
                checked: root.tailscaleState === "Running"
                busy: actionProcess.running
                accessibleName: "Tailscale"
                onToggled: root.toggleTailscale()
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
