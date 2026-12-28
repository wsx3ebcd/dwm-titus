import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core

pragma ComponentBehavior: Bound

// CPU, memory, temperature, fan, disk and uptime. Closed: no timer, no process.
// Open: one 2.5 s timer reads /proc and /sys files directly (FileView, no spawns).
// The only process is one discovery run per open (sensor paths and `df`).
ClickAwayPopup {
    id: root

    required property var panelWindow
    property bool open: false

    property real cpuTotal: -1
    property var coreLoad: []
    property string load: "--"
    property string memText: "--"
    property string swapText: "--"
    property real memUsed: 0
    property string tempText: "--"
    property string fanText: "--"
    property string uptimeText: "--"
    property var disks: []
    property var lastStat: ({})

    function toggle() { open = !open; }
    function close() { open = false; }

    function fmtGiB(kib) { return (kib / 1048576).toFixed(1) + " GiB"; }

    function fmtBytes(value) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let amount = value;
        let unit = 0;
        while (amount >= 1024 && unit < units.length - 1) { amount /= 1024; unit++; }
        return amount.toFixed(amount >= 100 || unit === 0 ? 0 : 1) + " " + units[unit];
    }

    function parseStat(text) {
        const next = {};
        const cores = [];
        let total = -1;
        for (const line of text.split("\n")) {
            if (line.indexOf("cpu") !== 0) continue;
            const f = line.split(/\s+/);
            const values = f.slice(1).map(Number);
            const idle = values[3] + (values[4] || 0);
            const sum = values.reduce((a, b) => a + b, 0);
            const before = root.lastStat[f[0]];
            next[f[0]] = [idle, sum];
            if (!before) continue;
            const dt = sum - before[1];
            const busy = dt > 0 ? 1 - (idle - before[0]) / dt : 0;
            if (f[0] === "cpu") total = busy * 100;
            else cores.push(busy);
        }
        root.lastStat = next;
        if (total >= 0) {
            root.cpuTotal = total;
            root.coreLoad = cores;
        }
    }

    function parseMem(text) {
        const m = {};
        for (const line of text.split("\n")) {
            const f = line.split(/\s+/);
            if (f.length >= 2) m[f[0]] = Number(f[1]);
        }
        const used = m["MemTotal:"] - m["MemAvailable:"];
        root.memUsed = used / m["MemTotal:"];
        root.memText = root.fmtGiB(used) + " / " + root.fmtGiB(m["MemTotal:"]);
        root.swapText = m["SwapTotal:"] > 0
            ? root.fmtGiB(m["SwapTotal:"] - m["SwapFree:"]) + " / " + root.fmtGiB(m["SwapTotal:"]) : "none";
    }

    function formatUptime(seconds) {
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor(seconds % 86400 / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        return (days > 0 ? days + " d " : "") + hours + " h " + minutes + " min";
    }

    function sample() {
        loadFile.reload();
        statFile.reload();
        memFile.reload();
        uptimeFile.reload();
        parseStat(statFile.text());
        parseMem(memFile.text());
        root.load = loadFile.text().split(" ").slice(0, 3).join("  ");
        root.uptimeText = formatUptime(Number(uptimeFile.text().split(" ")[0]));
        if (tempFile.path.length > 0) {
            tempFile.reload();
            const t = Number(tempFile.text());
            root.tempText = t > 0 ? Math.round(t / 1000) + " \u00b0C" : "--";
        }
        if (fanFile.path.length > 0) {
            fanFile.reload();
            const rpm = Number(fanFile.text());
            root.fanText = rpm > 0 ? rpm + " rpm" : "off";
        }
    }

    function parseDiscovery(text) {
        const disks = [];
        let temp = "";
        let fan = "";
        for (const line of text.split("\n")) {
            if (line.indexOf("temp=") === 0) temp = line.slice(5);
            else if (line.indexOf("fan=") === 0) fan = line.slice(4);
            else if (line.indexOf("df=") === 0) {
                const f = line.slice(3).split(/\s+/);
                if (f.length >= 3) disks.push({ "label": f[2], "used": Number(f[0]), "total": Number(f[1]) });
            }
        }
        tempFile.path = temp;
        fanFile.path = fan;
        root.disks = disks;
        root.sample();
    }

    visible: open && panelWindow !== null && panelWindow.screen !== null
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(400), panelWindow.width) : 400
    popupHeight: card.wantedHeight
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: root.close()

    onVisibleChanged: {
        if (visible) {
            root.sample();
            discovery.running = true;
        } else {
            root.lastStat = ({});
            root.cpuTotal = -1;
            root.coreLoad = [];
        }
    }

    FileView { id: statFile; path: "/proc/stat"; blockLoading: true }
    FileView { id: memFile; path: "/proc/meminfo"; blockLoading: true }
    FileView { id: loadFile; path: "/proc/loadavg"; blockLoading: true }
    FileView { id: uptimeFile; path: "/proc/uptime"; blockLoading: true }
    FileView { id: tempFile; blockLoading: true }
    FileView { id: fanFile; blockLoading: true }

    Timer {
        interval: 2500
        repeat: true
        running: root.visible
        onTriggered: root.sample()
    }

    Process {
        id: discovery

        command: ["sh", "-c", [
            'for h in /sys/class/hwmon/hwmon*; do n=$(cat "$h/name" 2>/dev/null)',
            '  case "$n" in coretemp|k10temp|zenpower) [ -r "$h/temp1_input" ] && [ -z "$t" ] && t="$h/temp1_input";; esac',
            '  [ -r "$h/fan1_input" ] && { [ "$n" = thinkpad ] || [ -z "$f" ]; } && f="$h/fan1_input"',
            'done',
            'if [ -z "$t" ]; then for z in /sys/class/thermal/thermal_zone*; do',
            '  case "$(cat "$z/type" 2>/dev/null)" in x86_pkg_temp|acpitz) t="$z/temp"; break;; esac; done; fi',
            'echo "temp=$t"; echo "fan=$f"',
            'df -P -B1 / /home 2>/dev/null | awk \'NR>1 && !seen[$1]++ {print "df=" $3, $2, $6}\'',
            'exit 0'
        ].join("\n")]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseDiscovery(this.text) }
    }

    ExtraCard {
        id: card

        anchors.fill: parent
        onEscapePressed: root.close()

        ExtraHeader {
            icon: String.fromCodePoint(0xF061A)
            title: "System"
            subtitle: "Up " + root.uptimeText
        }

        SectionLabel { label: "CPU " + (root.cpuTotal < 0 ? "--" : Math.round(root.cpuTotal) + "%") }

        // Per-core bars: one thin column per core, height = load.
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.scaledSize(36)
            spacing: Theme.spacingSm

            Repeater {
                model: root.coreLoad

                delegate: Rectangle {
                    id: coreBar

                    required property var modelData

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.controlRadius
                    color: Theme.controlNormalFill
                    border.color: Theme.controlNormalBorder
                    border.width: Theme.controlBorderWidth

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Math.round(parent.height * Math.max(0.03, coreBar.modelData))
                        radius: parent.radius
                        color: coreBar.modelData > 0.85 ? Theme.danger : coreBar.modelData > 0.6 ? Theme.warning : Theme.accent
                    }
                }
            }
        }

        StatGrid {
            rows: [
                { "label": "Load", "value": root.load },
                { "label": "Temperature", "value": root.tempText },
                { "label": "Memory", "value": root.memText },
                { "label": "Swap", "value": root.swapText },
                { "label": "Fan", "value": root.fanText },
                { "label": "Cores", "value": root.coreLoad.length > 0 ? String(root.coreLoad.length) : "--" }
            ]
        }

        PanelSeparator { visible: root.disks.length > 0 }

        SectionLabel { visible: root.disks.length > 0; label: "Disk" }

        Repeater {
            model: root.disks

            delegate: ColumnLayout {
                id: disk

                required property var modelData

                Layout.fillWidth: true
                spacing: Theme.spacingSm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: disk.modelData.label
                        color: Theme.menuMutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.smallFontSize
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.fmtBytes(disk.modelData.used) + " / " + root.fmtBytes(disk.modelData.total)
                        color: Theme.textStrong
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.smallFontSize
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaledSize(6)
                    radius: height / 2
                    color: Theme.controlNormalFill
                    border.color: Theme.controlNormalBorder
                    border.width: Theme.controlBorderWidth

                    Rectangle {
                        width: Math.round(parent.width * Math.min(1, disk.modelData.used / Math.max(1, disk.modelData.total)))
                        height: parent.height
                        radius: parent.radius
                        color: disk.modelData.used / Math.max(1, disk.modelData.total) > 0.9 ? Theme.danger : Theme.accent
                    }
                }
            }
        }
    }
}
