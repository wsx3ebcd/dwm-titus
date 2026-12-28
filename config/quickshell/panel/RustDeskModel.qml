import QtQuick
import Quickshell
import Quickshell.Io

// RustDesk state for the bar pill and panel. One long-lived listener:
// `xprop -spy` blocks until the window list changes, so nothing runs in between.
// The RustDesk connection-manager (cm) window sits on tag 9 (see window-rules.toml)
// and its title is "<peer> - RustDesk"; it exists only while someone is connected.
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
            root.remoteUser = f[1] || "";
            root.connectedSince = f[2] || "";
            root.connected = true;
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
        command: ["sh", "-c", [
            'echo "id $(rustdesk --get-id 2>/dev/null)"',
            'xprop -root -spy _NET_CLIENT_LIST 2>/dev/null | while read -r _; do',
            '  title=$(xdotool search --class rustdesk getwindowname %@ 2>/dev/null | grep " - RustDesk$" | head -n1)',
            '  if [ -n "$title" ]; then',
            '    pid=$(pgrep -o -f "^([^ ]*/)?rustdesk --cm\\$")',
            '    since=$([ -n "$pid" ] && ps -o lstart= -p "$pid" | awk \'{print $4}\')',
            '    printf "conn\\t%s\\t%s\\n" "${title% - RustDesk}" "$since"',
            '  else',
            '    echo idle',
            '  fi',
            'done'
        ].join("\n")]
        stdout: SplitParser {
            onRead: data => root.applyLine(data.trim())
        }
    }

    function disconnect() {
        Quickshell.execDetached(["pkill", "-f", "^([^ ]*/)?rustdesk --cm$"]);
    }

    function copyId() {
        if (root.rustdeskId.length > 0) {
            Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | xclip -selection clipboard', "sh", root.rustdeskId]);
        }
    }

    function openRustDesk() {
        Quickshell.execDetached(["rustdesk"]);
    }
}
