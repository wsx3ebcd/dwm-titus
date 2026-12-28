import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool connected: false
    property string remoteUser: ""
    property string connectedSince: ""
    property string rustdeskId: ""

    // Event-driven watcher: monitors _NET_CLIENT_LIST for window changes (no polling/timers)
    readonly property var connectionWatcher: Process {
        running: true
        command: ["sh", "-c", `
            rustdesk --get-id 2>/dev/null || echo 'Loading...'
            
            # Watch _NET_CLIENT_LIST for any window map/unmap, then check RustDesk windows
            xprop -root -spy _NET_CLIENT_LIST 2>/dev/null | while read -r line; do
                # On any client list change, check cm process and windows
                if pgrep -f 'rustdesk --cm' >/dev/null 2>&1; then
                    # cm running: get cm window title
                    title=$(xdotool search --class rustdesk getwindowname %@ 2>/dev/null | grep ' - RustDesk$' | head -1)
                    if [ -n "$title" ]; then
                        echo "$title"
                    else
                        echo 'disconnected'
                    fi
                else
                    echo 'disconnected'
                fi
            done
        `]
        
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                
                // First line is the ID
                if (root.rustdeskId === "") {
                    root.rustdeskId = line;
                    return;
                }
                
                if (line === "disconnected" || line === "") {
                    root.connected = false;
                    root.remoteUser = "";
                    root.connectedSince = "";
                } else {
                    // Window title: "username - RustDesk"
                    const match = line.match(/^(.+) - RustDesk$/);
                    if (match) {
                        if (!root.connected) {
                            root.connectedSince = new Date().toLocaleTimeString();
                        }
                        root.connected = true;
                        root.remoteUser = match[1];
                    }
                }
            }
        }
    }

    function disconnect() {
        Process.exec("pkill", ["-f", "rustdesk --cm"]);
        root.connected = false;
        root.remoteUser = "";
        root.connectedSince = "";
    }

    function copyId() {
        if (root.rustdeskId !== "" && root.rustdeskId !== "Loading...") {
            Process.exec("sh", ["-c", `echo -n '${root.rustdeskId}' | xclip -selection clipboard`]);
        }
    }

    function openRustDesk() {
        Process.exec("rustdesk", []);
    }
}
