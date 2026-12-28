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

    Repeater {
        model: root.desktopState.runningApps

        delegate: RunningAppItem {
            required property var modelData
            app: modelData
            trayItem: TrayMatch.find(SystemTray.items.values, modelData.appClass)
            active: modelData.appClass === root.desktopState.activeWindowClass
            onFocusRequested: windowId => root.desktopState.focusWindow(windowId)
        }
    }
}
