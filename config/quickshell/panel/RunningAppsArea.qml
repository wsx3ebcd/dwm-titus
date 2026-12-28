pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import qs.core
import "../core/TrayMatch.js" as TrayMatch

RowLayout {
    id: root

    required property var desktopState
    spacing: Theme.panelGap

    // Rows are added and removed one by one so existing delegates survive a state update.
    ListModel { id: appsModel }

    function syncApps() {
        const apps = root.desktopState.runningApps;
        const ids = apps.map(a => a.windowId);
        for (let i = appsModel.count - 1; i >= 0; i--) {
            if (ids.indexOf(appsModel.get(i).windowId) < 0) appsModel.remove(i);
        }
        apps.forEach((a, i) => {
            let at = -1;
            for (let j = i; j < appsModel.count; j++) {
                if (appsModel.get(j).windowId === a.windowId) { at = j; break; }
            }
            if (at < 0) {
                appsModel.insert(i, { "windowId": a.windowId, "appClass": a.appClass });
            } else {
                if (at !== i) appsModel.move(at, i, 1);
                if (appsModel.get(i).appClass !== a.appClass) appsModel.setProperty(i, "appClass", a.appClass);
            }
        });
    }

    Component.onCompleted: syncApps()

    Connections {
        target: root.desktopState
        function onRunningAppsChanged() { root.syncApps(); }
    }

    Repeater {
        model: appsModel

        delegate: RunningAppItem {
            required property string windowId
            required property string appClass
            app: ({ "windowId": windowId, "appClass": appClass })
            trayItem: TrayMatch.find(SystemTray.items.values, appClass)
            active: appClass === root.desktopState.activeWindowClass
            onFocusRequested: id => root.desktopState.focusWindow(id)
        }
    }
}
