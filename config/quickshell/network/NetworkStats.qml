import QtQuick
import Quickshell.Io

// Live link details for the network panel. Nothing runs while `active` is false:
// no timer, no process. Info is read once on open and again when the network
// model reports a change (its nmcli monitor stream); only the counters and the
// gateway ping are sampled, one process at a time.
Item {
    id: root

    property bool active: false

    property string device: ""
    property string connection: ""
    property string connectivity: ""
    property string ip: ""
    property string gateway: ""
    property string dns: ""
    property bool ignoreAutoDns: false
    property string radio: ""
    property bool hasQr: false
    property bool hasSpeed: false

    property real rxRate: -1
    property real txRate: -1
    property real rxTotal: -1
    property real txTotal: -1
    property real pingMs: -1
    property int lossPercent: -1

    readonly property string dnsProvider: {
        if (root.connection.length === 0) return "";
        if (root.dns.length === 0 || !root.ignoreAutoDns) return "dhcp";
        if (root.dns === "1.1.1.1,1.0.0.1" || root.dns === "1.1.1.1") return "cloudflare";
        if (root.dns === "8.8.8.8,8.8.4.4" || root.dns === "8.8.8.8") return "google";
        return "custom";
    }

    property bool infoPending: false
    property real lastSampleMs: 0
    property real lastRx: -1
    property real lastTx: -1
    property var pingHistory: []

    function refreshInfo() {
        if (!root.active) return;
        if (infoProcess.running) {
            root.infoPending = true;
            return;
        }
        infoProcess.running = true;
    }

    function parseInfo(text) {
        const values = { "dev": "", "radio": "", "conn": "", "connectivity": "", "dns": "", "ignore": "", "qr": "", "speed": "" };
        let ip = "";
        let gateway = "";
        for (const line of text.split("\n")) {
            const split = line.indexOf("=");
            if (split < 0) continue;
            const key = line.slice(0, split);
            const value = line.slice(split + 1);
            if (key === "ip4") {
                if (ip.length === 0) ip = value.split("/")[0];
            } else if (key === "gw") {
                gateway = value;
            } else if (key in values) {
                values[key] = value;
            }
        }
        if (values.dev !== root.device) root.resetSamples();
        root.device = values.dev;
        root.connection = values.conn;
        root.connectivity = values.connectivity;
        root.radio = values.radio;
        root.dns = values.dns;
        root.ignoreAutoDns = values.ignore === "yes";
        root.hasQr = values.qr === "yes";
        root.hasSpeed = values.speed === "yes";
        root.ip = ip;
        root.gateway = gateway;
    }

    function resetSamples() {
        root.rxRate = -1;
        root.txRate = -1;
        root.rxTotal = -1;
        root.txTotal = -1;
        root.pingMs = -1;
        root.lossPercent = -1;
        root.lastRx = -1;
        root.lastTx = -1;
        root.pingHistory = [];
    }

    function parseSample(text, startedMs) {
        let rx = -1;
        let tx = -1;
        let ping = "";
        for (const line of text.split("\n")) {
            if (line.indexOf("rx=") === 0) rx = Number(line.slice(3));
            else if (line.indexOf("tx=") === 0) tx = Number(line.slice(3));
            else if (line.indexOf("ping=") === 0) ping = line.slice(5);
        }
        if (isNaN(rx) || isNaN(tx) || rx < 0 || tx < 0) return;
        if (root.lastRx >= 0 && startedMs > root.lastSampleMs && rx >= root.lastRx && tx >= root.lastTx) {
            const seconds = (startedMs - root.lastSampleMs) / 1000;
            root.rxRate = (rx - root.lastRx) / seconds;
            root.txRate = (tx - root.lastTx) / seconds;
        }
        root.lastRx = rx;
        root.lastTx = tx;
        root.lastSampleMs = startedMs;
        root.rxTotal = rx;
        root.txTotal = tx;
        if (root.gateway.length > 0) {
            const history = root.pingHistory.concat([ping.length > 0 ? Number(ping) : -1]).slice(-10);
            root.pingHistory = history;
            root.pingMs = ping.length > 0 ? Number(ping) : root.pingMs;
            root.lossPercent = Math.round(100 * history.filter(value => value < 0).length / history.length);
        }
    }

    onActiveChanged: {
        if (active) {
            root.refreshInfo();
            if (!checkProcess.running) checkProcess.running = true;
        } else {
            root.infoPending = false;
            if (infoProcess.running) infoProcess.running = false;
            if (sampleProcess.running) sampleProcess.running = false;
            if (checkProcess.running) checkProcess.running = false;
            root.resetSamples();
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.active && root.device.length > 0
        onTriggered: {
            if (sampleProcess.running) return;
            sampleProcess.startedMs = Date.now();
            sampleProcess.running = true;
        }
    }

    Process {
        id: infoProcess

        command: ["sh", "-c", [
            'dev=$(nmcli -t -f DEVICE,TYPE,STATE device | awk -F: \'$3=="connected"&&$2=="wifi"{print $1;exit}\')',
            '[ -n "$dev" ] || dev=$(nmcli -t -f DEVICE,TYPE,STATE device | awk -F: \'$3=="connected"&&$2=="ethernet"{print $1;exit}\')',
            'printf "dev=%s\\nradio=%s\\nconnectivity=%s\\n" "$dev" "$(nmcli radio wifi)" "$(nmcli -t -g CONNECTIVITY general)"',
            'if [ -n "$dev" ]; then',
            '  conn=$(nmcli -t -g GENERAL.CONNECTION device show "$dev")',
            '  printf "conn=%s\\n" "$conn"',
            '  nmcli -t -f IP4.ADDRESS,IP4.GATEWAY device show "$dev" | sed -n \'s/^IP4.ADDRESS\\[[0-9]*\\]:/ip4=/p;s/^IP4.GATEWAY:/gw=/p\'',
            '  if [ -n "$conn" ]; then',
            '    printf "dns=%s\\nignore=%s\\n" "$(nmcli -t -g ipv4.dns connection show "$conn")" "$(nmcli -t -g ipv4.ignore-auto-dns connection show "$conn")"',
            '  fi',
            'fi',
            'command -v qrencode >/dev/null 2>&1 && echo qr=yes',
            'command -v speedtest-cli >/dev/null 2>&1 && echo speed=yes',
            'exit 0'
        ].join("\n")]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseInfo(this.text) }
        onRunningChanged: {
            if (!running && root.infoPending) {
                root.infoPending = false;
                root.refreshInfo();
            }
        }
    }

    // One cached-state read already happens in infoProcess; this asks NetworkManager
    // to probe once so a fresh captive portal is noticed when the panel opens.
    Process {
        id: checkProcess

        command: ["nmcli", "-t", "networking", "connectivity", "check"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const value = this.text.trim();
                if (value.length > 0) root.connectivity = value;
            }
        }
    }

    Process {
        id: sampleProcess

        property real startedMs: 0

        command: ["sh", "-c", [
            'rx=$(cat "/sys/class/net/$1/statistics/rx_bytes" 2>/dev/null)',
            'tx=$(cat "/sys/class/net/$1/statistics/tx_bytes" 2>/dev/null)',
            'printf "rx=%s\\ntx=%s\\n" "$rx" "$tx"',
            'if [ -n "$2" ]; then',
            '  ms=$(ping -n -c 1 -W 1 "$2" 2>/dev/null | sed -n \'s/.*time=\\([0-9.]*\\).*/\\1/p\')',
            '  printf "ping=%s\\n" "$ms"',
            'fi'
        ].join("\n"), "dwm-network-sample", root.device, root.gateway]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseSample(this.text, sampleProcess.startedMs) }
    }
}
