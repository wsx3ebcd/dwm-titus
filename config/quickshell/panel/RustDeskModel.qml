import QtQuick
import Quickshell
import Quickshell.Io

// RustDesk state for the bar pill and panel. One long-lived listener that only wakes on
// "Connection opened/closed" lines in the RustDesk server log (tail -F), so nothing runs
// between sessions. The cm window is hidden by a dwm rule (config/window-rules.toml), not
// here. The peer name comes from the cm window title once RustDesk sets it; until then the
// bar shows the peer address from the log line.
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
        command: ["bash", "-c", [
            'log="$HOME/.local/share/logs/RustDesk/server/rustdesk_rCURRENT.log"',
            'pat="^([^ ]*/)?rustdesk --cm(-no-ui)?\$"',
            'echo "id $(rustdesk --get-id 2>/dev/null)"',
            // The cm window gets its " - RustDesk" title after mapping; wait for it (no polling)
            // and print the peer name. Only windows owned by a --cm process count.
            'peer() {',
            '  local w p',
            '  for w in $(timeout 8 xdotool search --sync --all --class rustdesk --name " - RustDesk$" 2>/dev/null); do',
            '    p=$(xdotool getwindowpid "$w" 2>/dev/null) || continue',
            '    tr "\\0" " " <"/proc/$p/cmdline" 2>/dev/null | grep -q -- "--cm" || continue',
            '    w=$(xdotool getwindowname "$w"); printf "peer\\t%s\\n" "${w% - RustDesk}"; return',
            '  done',
            '}',
            'ids=" "',
            // Session already running when the bar starts (restart or hot reload).
            'if pid=$(pgrep -o -f "$pat"); then',
            '  printf "conn\\tremote\\t%s\\n" "$(ps -o lstart= -p "$pid" | awk \'{print $4}\')"',
            '  peer &',
            'fi',
            'tail -n0 -F "$log" 2>/dev/null | grep --line-buffered -E "Connection (opened|closed)" |',
            'while read -r _ _ _ _ _ id _ act from; do',
            '  case "$act" in',
            '    opened)',
            '      ids="$ids$id "',
            '      from=${from#from }; from=${from%:*}',
            '      printf "conn\\t%s\\t%s\\n" "${from:-remote}" "$(date +%H:%M:%S)"',
            '      peer & ;;',
            '    closed*)',
            '      ids=${ids/ $id / }',
            '      [ "$ids" = " " ] && echo idle ;;',
            '  esac',
            'done'
        ].join("\n")]
        stdout: SplitParser {
            onRead: data => root.applyLine(data.trim())
        }
    }

    // shortcut: RustDesk has no CLI or option to close one inbound session. Killing the cm
    // process drops the IPC link, so the server closes the session, but the peer sees an
    // error and may auto-reconnect. Upgrade only if RustDesk adds a close command.
    function disconnect() {
        Quickshell.execDetached(["pkill", "-f", "^([^ ]*/)?rustdesk --cm(-no-ui)?$"]);
        root.applyLine("idle");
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
