import QtQuick
import Quickshell
import Quickshell.Io

// RustDesk state for the bar pill and panel. One long-lived listener that only wakes on
// RustDesk server log lines (tail -F in rustdesk-watch.sh), so nothing runs between sessions.
// The log is only a wake-up; connected or idle is decided from the --cm process.
// The cm window is hidden by a dwm rule (config/window-rules.toml), not here. The peer name comes from the cm window titles (all of them) once RustDesk sets them;
// until then the bar shows the peer address from the log line.
QtObject {
    id: root

    property bool connected: false
    property string remoteUser: ""
    property string connectedSince: ""
    property string rustdeskId: ""
    // Set once at start; the watcher and the pill stay off when RustDesk is not installed.
    property bool installed: false

    function applyLine(line) {
        if (line.indexOf("id ") === 0) {
            root.rustdeskId = line.slice(3).trim();
        } else if (line.indexOf("conn\t") === 0) {
            const f = line.split("\t");
            // A repeat while connected (second session, recheck) keeps the first time and name.
            if (!root.connected) {
                root.remoteUser = f[1] || "";
                root.connectedSince = f[2] || "";
            }
            root.connected = true;
        } else if (line.indexOf("peer\t") === 0) {
            root.remoteUser = line.slice(5);
        } else if (line === "idle") {
            root.connected = false;
            root.remoteUser = "";
            root.connectedSince = "";
        }
    }

    readonly property var detector: Process {
        running: true
        command: ["sh", "-c", "command -v rustdesk"]
        onExited: exitCode => root.installed = exitCode === 0
    }

    readonly property var watcher: Process {
        running: root.installed
        command: ["bash", Qt.resolvedUrl("rustdesk-watch.sh").toString().replace("file://", "")]
        stdout: SplitParser {
            onRead: data => root.applyLine(data.trim())
        }
    }

    // shortcut: RustDesk has no CLI or option to close one inbound session. Killing the cm
    // process drops the IPC link, so the server closes the session, but the peer sees an
    // error and may auto-reconnect. Upgrade only if RustDesk adds a close command.
    // The pill goes idle only when no --cm process is left (waits by pid, no polling).
    readonly property var killer: Process {
        command: ["sh", "-c", [
            'pids=$(pgrep -f "$1"); pkill -f "$1"',
            'for p in $pids; do timeout 3 tail --pid=$p -f /dev/null 2>/dev/null; done',
            '! pgrep -f "$1" >/dev/null'
        ].join("\n"), "sh", "^([^ ]*/)?rustdesk --cm(-no-ui)?$"]
        onExited: exitCode => { if (exitCode === 0) root.applyLine("idle"); }
    }

    function disconnect() {
        root.killer.running = true;
    }

    function copyId() {
        Quickshell.execDetached(["sh", "-c", [
            'id=$1; [ -n "$id" ] || id=$(rustdesk --get-id 2>/dev/null); [ -n "$id" ] || exit 1',
            'command -v xclip >/dev/null 2>&1 || { notify-send "RustDesk" "Copy ID needs xclip"; exit 1; }',
            'printf %s "$id" | xclip -selection clipboard -i >/dev/null 2>&1'
        ].join("\n"), "sh", root.rustdeskId]);
    }

    function openRustDesk() {
        Quickshell.execDetached(["rustdesk"]);
    }
}
