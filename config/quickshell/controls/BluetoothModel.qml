import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import qs.core

// Event-driven: state comes from Quickshell.Bluetooth (BlueZ over D-Bus, signals only).
// No process or timer runs while idle. Pair keeps the helper (BlueZ agent needed) and runs on click only.
Scope {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool initialLoading: false

    property bool visible: false
    property bool settingsVisible: false
    property bool busy: pairProcess.running
    property string statusText: "BT unavailable"
    property string providerState: adapter ? "available" : "failure"
    property string providerDetail: adapter ? "" : "No Bluetooth adapter"
    property string daemonState: adapter ? "running" : "unknown"
    property string adapterState: adapter ? "present" : "unknown"
    property string operationState: adapter ? "delegated" : "unavailable"
    property var adapters: []
    property var devices: []
    property string message: ""
    property string actionOrigin: ""
    property string actionName: ""
    property string actionAddress: ""
    property bool actionFailed: false
    readonly property bool available: adapter !== null
    readonly property bool powered: adapter !== null && adapter.enabled
    readonly property bool scanning: adapter !== null && adapter.discovering
    readonly property string adapterName: adapter ? (adapter.name || "Bluetooth") : "Bluetooth"
    readonly property bool actionsAvailable: operationState === "delegated"
    readonly property bool active: true

    function open() {
        root.visible = true;
        root.rebuild();
    }

    function close() {
        root.visible = false;
        root.message = "";
        root.stopScanIfUnused();
    }

    function openSettings() {
        root.settingsVisible = true;
        root.rebuild();
    }

    function closeSettings() {
        root.settingsVisible = false;
        root.stopScanIfUnused();
    }

    function stopScanIfUnused() {
        if (!root.visible && !root.settingsVisible && root.adapter && root.adapter.discovering)
            root.adapter.discovering = false;
    }

    function toggle() {
        if (root.visible) root.close(); else root.open();
    }

    function findDevice(address) {
        if (!root.adapter) return null;
        for (const device of root.adapter.devices.values) {
            if (device.address === address) return device;
        }
        return null;
    }

    function refresh(scan) {
        if (scan) {
            if (root.adapter && root.adapter.enabled) root.adapter.discovering = !root.adapter.discovering;
            return;
        }
        root.rebuild();
    }

    function rebuild() {
        const adapter = root.adapter;
        if (!adapter) {
            root.devices = [];
            root.adapters = [];
            root.statusText = "BT unavailable";
            return;
        }
        const rows = [];
        let connected = 0;
        for (const device of adapter.devices.values) {
            if (device.connected) connected++;
            let battery = -1;
            if (device.batteryAvailable) battery = Math.round((device.battery <= 1 ? device.battery * 100 : device.battery));
            rows.push({ "address": device.address, "name": device.name || device.deviceName || "",
                "icon": device.icon || "", "paired": device.paired, "trusted": device.trusted,
                "connected": device.connected, "connecting": device.state === BluetoothDeviceState.Connecting,
                "battery": battery });
        }
        const rank = row => row.connected ? 0 : row.paired ? 1 : 2;
        rows.sort((a, b) => rank(a) - rank(b) || (a.name || a.address).localeCompare(b.name || b.address));
        root.devices = rows;
        root.adapters = [{ "name": adapter.name, "powered": adapter.enabled, "discovering": adapter.discovering }];
        root.statusText = !adapter.enabled ? "BT off" : "BT " + connected;
    }

    function action(name, args, origin) {
        if (root.busy) return;
        const actionArgs = args || [];
        const address = actionArgs.length > 0 && name !== "bluetooth-power" ? actionArgs[0] : "";
        if (address.length > 0 && !/^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$/.test(address)) {
            root.message = "Invalid Bluetooth device address";
            return;
        }
        if (!root.adapter) return;
        root.actionFailed = false;
        root.actionOrigin = origin || "panel";
        root.actionName = name;
        root.actionAddress = address;
        const device = address.length > 0 ? root.findDevice(address) : null;
        if (name === "bluetooth-power") {
            root.adapter.enabled = actionArgs[0] === "on";
            return;
        }
        if (!device) { root.message = "Device not found"; return; }
        if (name === "bluetooth-connect") device.connect();
        else if (name === "bluetooth-disconnect") device.disconnect();
        else if (name === "bluetooth-trust") device.trusted = true;
        else if (name === "bluetooth-remove") device.forget();
        else if (name === "bluetooth-pair") {
            root.message = "Pairing " + address;
            pairProcess.command = Commands.controlsHelperCommand("bluetooth-pair", [address]);
            pairProcess.running = true;
        }
    }

    Timer {
        id: rebuildTimer
        interval: 150
        onTriggered: root.rebuild()
    }

    // One watcher per device; any field change schedules one debounced rebuild.
    Instantiator {
        model: root.adapter ? root.adapter.devices : null
        delegate: QtObject {
            required property var modelData
            readonly property string sig: [modelData.connected, modelData.paired, modelData.trusted,
                modelData.name, modelData.batteryAvailable, modelData.battery, modelData.state, modelData.icon].join("|")
            onSigChanged: rebuildTimer.restart()
        }
        onObjectAdded: rebuildTimer.restart()
        onObjectRemoved: rebuildTimer.restart()
    }

    Connections {
        target: root.adapter
        function onEnabledChanged() { rebuildTimer.restart(); }
        function onDiscoveringChanged() { rebuildTimer.restart(); if (root.adapter && root.adapter.discovering) scanTimeout.restart(); else scanTimeout.stop(); }
        function onNameChanged() { rebuildTimer.restart(); }
    }

    onAdapterChanged: rebuildTimer.restart()
    Component.onCompleted: root.rebuild()

    // Discovery drains power: stop it after 30 s. Runs only while scanning.
    Timer {
        id: scanTimeout
        interval: 30000
        onTriggered: if (root.adapter) root.adapter.discovering = false
    }

    Process {
        id: pairProcess
        command: ["sh", "-c", "exit 0"]
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim().length > 0) {
                root.actionFailed = true;
                root.message = "pair failed for " + root.actionAddress;
            }
        }
        onRunningChanged: if (!running) {
            if (!root.actionFailed) {
                root.message = "";
                const device = root.findDevice(root.actionAddress);
                if (device && device.paired) { device.trusted = true; device.connect(); }
            }
            root.rebuild();
        }
    }
}
