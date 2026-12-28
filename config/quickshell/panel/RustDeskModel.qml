import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool connected: false
    property string remoteUser: ""
    property string connectedSince: ""
    property string rustdeskId: ""

    // Check connection state every 3 seconds while monitoring
    readonly property var connectionTimer: Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: root.checkConnection()
    }

    // ID reader - runs once at startup
    Component.onCompleted: {
        const idResult = Process.exec("sh", ["-c", "rustdesk --get-id 2>/dev/null || echo 'Loading...'"]);
        root.rustdeskId = idResult.stdout.trim();
    }

    function checkConnection() {
        // Check if cm process is running and get window title
        const result = Process.exec("sh", ["-c", 
            "pgrep -f 'rustdesk --cm' >/dev/null && xdotool search --class rustdesk 2>/dev/null | while read wid; do xdotool getwindowname $wid 2>/dev/null; done | grep -E ' - RustDesk$' | head -1 || echo ''"
        ]);
        
        const title = result.stdout.trim();
        if (title && title !== "") {
            // Extract username from "username - RustDesk"
            const match = title.match(/^(.+) - RustDesk$/);
            if (match) {
                if (!root.connected) {
                    root.connectedSince = new Date().toLocaleTimeString();
                }
                root.connected = true;
                root.remoteUser = match[1];
            } else {
                root.connected = false;
                root.remoteUser = "";
                root.connectedSince = "";
            }
        } else {
            root.connected = false;
            root.remoteUser = "";
            root.connectedSince = "";
        }
    }

    function disconnect() {
        // Kill the connection manager to drop the session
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
