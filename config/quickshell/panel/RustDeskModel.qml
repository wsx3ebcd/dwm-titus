import QtQuick
import Quickshell
import Quickshell.Io

// RustDesk state for the bar pill and panel. One long-lived listener:
// `xprop -spy` blocks until the window list changes, so nothing runs in between.
// A session is the `rustdesk --cm` (or `--cm-no-ui`) process, which exists only while
// someone is connected. Its "<peer> - RustDesk" window is unmapped so it never shows in
// dwm; the peer name comes from that title, else the server log.
// Events: window list changes and Connection opened/closed lines in the server log.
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
            'log="$HOME/.local/share/logs/RustDesk/server/rustdesk_rCURRENT.log"',
            'pat="^([^ ]*/)?rustdesk --cm(-no-ui)?\\$"',
            '{',
            '  xprop -root -spy _NET_CLIENT_LIST 2>/dev/null &',
            '  tail -n0 -F "$log" 2>/dev/null | grep --line-buffered -E "Connection (opened|closed)" &',
            '  wait',
            '} | while read -r _; do',
            '  sleep 1',
            '  pid=$(pgrep -o -f "$pat")',
            '  if [ -z "$pid" ]; then echo idle; continue; fi',
            '  for i in 1 2 3 4 5; do',
            '    title=$(xdotool search --all --pid "$pid" --name " - RustDesk$" getwindowname %@ 2>/dev/null | head -n1)',
            '    [ -n "$title" ] && break; sleep 1',
            '  done',
            // shortcut: RustDesk on Linux has no option to hide the cm window and sets its
            // title after mapping, so a dwm rule cannot catch it. Unmap only the cm process's
            // own window; the cm process keeps the session alive, the bar is the only UI.
            '  xdotool search --all --pid "$pid" --name " - RustDesk$" windowunmap %@ 2>/dev/null',
            '  who="${title% - RustDesk}"',
            '  [ -z "$title" ] && who=$(grep "Connection opened from" "$log" 2>/dev/null | tail -n1 | sed "s/.*from \\(.*\\):[0-9]*\\./\\1/")',
            '  since=$(ps -o lstart= -p "$pid" | awk \'{print $4}\')',
            '  printf "conn\\t%s\\t%s\\n" "${who:-remote}" "$since"',
            'done'
        ].join("\n")]
        stdout: SplitParser {
            onRead: data => root.applyLine(data.trim())
        }
    }

    function disconnect() {
        Quickshell.execDetached(["pkill", "-f", "^([^ ]*/)?rustdesk --cm(-no-ui)?$"]);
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
