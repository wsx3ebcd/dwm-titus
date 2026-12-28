import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool visible: false
    property double timestamp: Date.now()
    // World clock zones (IANA names). Edit here to change the two shown zones.
    property var zones: ["Asia/Kolkata", "UTC"]
    property var zoneTimes: ["", ""]
    readonly property string timeText: Qt.formatTime(new Date(root.timestamp), "h:mm AP")
    readonly property string dateText: Qt.formatDate(new Date(root.timestamp), "dddd, d MMMM yyyy")
    readonly property var weekNumbers: {
        const out = [];
        for (let row = 0; row < 6; row++) {
            const first = root.days[row * 7];
            // ISO week: week of the Thursday in this Monday-first row.
            const thu = new Date(first.year, first.month, first.day + 3);
            const jan4 = new Date(thu.getFullYear(), 0, 4);
            out.push(1 + Math.round(((thu - jan4) / 86400000 - 3 + (jan4.getDay() + 6) % 7) / 7));
        }
        return out;
    }
    property int year: new Date(root.timestamp).getFullYear()
    property int month: new Date(root.timestamp).getMonth()
    readonly property string monthTitle: Qt.formatDate(new Date(root.year, root.month, 1), "MMMM yyyy")
    readonly property var days: {
        const first = new Date(root.year, root.month, 1);
        const offset = (first.getDay() + 6) % 7;
        const today = new Date(root.timestamp);
        const rows = [];
        for (let index = 0; index < 42; index++) {
            const date = new Date(root.year, root.month, index - offset + 1);
            rows.push({ day: date.getDate(), month: date.getMonth(), year: date.getFullYear(), current: date.getMonth() === root.month,
                today: date.toDateString() === today.toDateString() });
        }
        return rows;
    }
    function today() {
        const now = new Date(root.timestamp);
        root.year = now.getFullYear(); root.month = now.getMonth();
    }
    function changeMonth(delta) {
        const date = new Date(root.year, root.month + delta, 1);
        root.year = date.getFullYear(); root.month = date.getMonth();
    }
    function toggle() { if (!root.visible) root.today(); root.visible = !root.visible; }
    function close() { root.visible = false; }

    // Zone clocks refresh on open and on each minute tick, only while visible.
    function refreshZones() {
        if (!root.visible || zoneProcess.running) return;
        const valid = root.zones.filter(zone => /^[A-Za-z0-9_+\-\/]+$/.test(zone));
        zoneProcess.command = ["sh", "-c", 'for z; do TZ="$z" date "+%-I:%M %p"; done', "sh"].concat(valid);
        zoneProcess.running = true;
    }
    onVisibleChanged: refreshZones()
    onTimestampChanged: refreshZones()

    Process {
        id: zoneProcess
        stdout: StdioCollector {
            onStreamFinished: root.zoneTimes = this.text.trim().split("\n")
        }
    }
}
