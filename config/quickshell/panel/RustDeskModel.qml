import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool connected: false
    property string remoteUser: ""
    property string connectedSince: ""
    property string rustdeskId: ""

    // Long-running watcher: waits for cm process, then checks window title on change
    readonly property var connectionWatcher: Process {
        running: true
        command: ["sh", "-c", `
            rustdesk --get-id 2>/dev/null || echo 'Loading...'
            while true; do
                if pgrep -f 'rustdesk --cm' >/dev/null 2>&1; then
                    # cm running: check window title, wait for change
                    xdotool search --class rustdesk 2>/dev/null | while read wid; do
                        xprop -id $wid -spy WM_NAME 2>/dev/null | while read line; do
                            echo "$line" | grep -o '".*"' | tr -d '"'
                        done
                    done
                else
                    # cm not running
                    echo 'disconnected'
                    sleep 2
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
