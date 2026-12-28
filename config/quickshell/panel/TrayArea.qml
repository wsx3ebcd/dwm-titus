import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import qs.core
import "../core/TrayMatch.js" as TrayMatch

RowLayout {
    id: root

    readonly property string orderPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/dwm-titus/tray-order.json"
    property var order: []
    property int dropIndex: -1
    // Running windows; a tray icon whose app has a window is shown there instead.
    property var runningApps: []

    // Items in display order. Computed freely, but the Repeater only sees shownItems,
    // which is replaced when the id list changes, so delegates (and a drag) survive.
    readonly property var visibleItems: {
        const items = SystemTray.items.values.filter(function(item) {
            const key = ((item.id || "") + " " + (item.title || "")).toLowerCase();
            if (item.id === "blueman" || item.id === "blueman-applet" || key.indexOf("rustdesk") !== -1) return false;
            return !root.runningApps.some(app => TrayMatch.matches(item, app.appClass));
        });
        const rank = id => {
            const i = root.order.indexOf(id);
            return i < 0 ? 1000 : i;
        };
        return items.map((item, i) => ({ item: item, i: i })).sort((a, b) => (rank(a.item.id) - rank(b.item.id)) || (a.i - b.i)).map(e => e.item);
    }
    readonly property string visibleKey: visibleItems.map(i => i.id).join("\n")
    property var shownItems: []
    onVisibleKeyChanged: shownItems = visibleItems
    visible: shownItems.length > 0
    spacing: Theme.compactSpacing

    // Index of the gap (0..n) closest to x, in this row's coordinates.
    function gapAt(x) {
        let gap = 0;
        for (let i = 0; i < itemRepeater.count; i++) {
            const it = itemRepeater.itemAt(i);
            if (it && x > it.x + it.width / 2) gap = i + 1;
        }
        return gap;
    }

    function commit(id, gap) {
        const ids = root.visibleItems.map(i => i.id);
        const from = ids.indexOf(id);
        if (from < 0) return;
        ids.splice(from, 1);
        ids.splice(gap > from ? gap - 1 : gap, 0, id);
        if (ids.join("\n") !== root.visibleItems.map(i => i.id).join("\n")) {
            root.order = ids;
            orderFile.setText(JSON.stringify({ "version": 1, "order": ids }) + "\n");
        }
    }

    FileView {
        id: orderFile

        path: root.orderPath
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const data = JSON.parse(orderFile.text());
                if (Array.isArray(data.order)) root.order = data.order.filter(x => typeof x === "string");
            } catch (e) {}
        }
    }

    Component.onCompleted: {
        shownItems = visibleItems;
        Quickshell.execDetached(["mkdir", "-p", orderPath.substring(0, orderPath.lastIndexOf("/"))]);
    }

    Repeater {
        id: itemRepeater

        model: root.shownItems

        delegate: TrayItem {
            required property var modelData
            required property int index

            lineLeft: root.dropIndex === index
            lineRight: root.dropIndex === index + 1 && index === itemRepeater.count - 1

            trayItem: modelData
            onDragMoved: x => {
                const gap = root.gapAt(x);
                // No line where a drop would not move the icon.
                root.dropIndex = (gap === index || gap === index + 1) ? -1 : gap;
            }
            onDragDropped: x => {
                const gap = root.gapAt(x);
                root.dropIndex = -1;
                root.commit(modelData.id, gap);
            }
            onDragCanceled: root.dropIndex = -1
        }
    }
}
