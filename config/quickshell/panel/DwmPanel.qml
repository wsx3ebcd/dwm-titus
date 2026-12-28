import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.core

pragma ComponentBehavior: Bound

// qmllint disable uncreatable-type
PanelWindow {
    id: root

    signal popupRequested(var panelWindow, string popupId)
    signal settingsSectionRequested(var panelWindow, string section)
    function updateCenterAnchorX() {
        const point = updateCenterIndicator.mapToGlobal(updateCenterIndicator.width / 2, 0);
        const screenX = root.screen && root.screen.x !== undefined ? root.screen.x : 0;
        return point.x - screenX;
    }

    function batteryIcon(percent, status) {
        // Battery glyphs from nf-md-battery family
        // Show plug while charging, otherwise show battery level
        if (status.toLowerCase() === "charging") {
            return "󰢜"; // nf-md-power-plug (0xF0A9C)
        }

        if (percent >= 90) return "󰁹"; // nf-md-battery (0xF0079)
        if (percent >= 80) return "󰂂"; // nf-md-battery-80 (0xF0082)
        if (percent >= 70) return "󰂁"; // nf-md-battery-70 (0xF0081)
        if (percent >= 60) return "󰂀"; // nf-md-battery-60 (0xF0080)
        if (percent >= 50) return "󰁿"; // nf-md-battery-50 (0xF007F)
        if (percent >= 40) return "󰁾"; // nf-md-battery-40 (0xF007E)
        if (percent >= 30) return "󰁽"; // nf-md-battery-30 (0xF007D)
        if (percent >= 20) return "󰁼"; // nf-md-battery-20 (0xF007C)
        if (percent >= 10) return "󰁻"; // nf-md-battery-10 (0xF007B)
        return "󰂎"; // nf-md-battery-outline (0xF008E)
    }

    required property var state

    // Dual battery (ThinkPad BAT0 + BAT1) straight from UPower: event driven, no timer, no process.
    readonly property var laptopBatteries: UPower.devices.values.filter(device => device.isLaptopBattery)
    readonly property var bat0: laptopBatteries.find(device => device.nativePath === "BAT0") || null
    readonly property var bat1: laptopBatteries.find(device => device.nativePath === "BAT1") || null
    property int bat0Percent: bat0 ? Math.round(bat0.percentage * 100) : -1
    property int bat1Percent: bat1 ? Math.round(bat1.percentage * 100) : -1
    property bool hasDualBattery: bat0Percent >= 0 && bat1Percent >= 0
    property string bat0Status: bat0 ? statusName(bat0.state) : "unknown"
    property string bat1Status: bat1 ? statusName(bat1.state) : "unknown"
    property bool acOnline: !UPower.onBattery
    property string dualBatteryLabel: hasDualBattery
        ? "BAT0: " + bat0Percent + "% (" + bat0Status + ")  BAT1: " + bat1Percent + "% (" + bat1Status + ")"
        : root.powerModel.batteryPercent.toString() + "% - " + root.powerModel.batteryStatus
    // On AC + both idle → show plug icon like desktop
    property bool showPlugIcon: acOnline && bat0Status !== "charging" && bat1Status !== "charging"
    property bool vpnAvailable: false
    property bool vpnActive: false
    property bool batteryOpen: false
    property bool systemOpen: false
    property bool displayOpen: false
    property bool vpnOpen: false
    property bool rustdeskOpen: false

    function statusName(state) {
        if (state === UPowerDeviceState.Charging) return "charging";
        if (state === UPowerDeviceState.Discharging) return "discharging";
        if (state === UPowerDeviceState.FullyCharged) return "full";
        return "idle";
    }

    function batteryColor(status, percent) {
        if (status === "charging") return Theme.accent;
        if (status === "discharging") {
            if (percent <= 15) return "#BF616A";  // red — low
            if (percent <= 30) return "#D08770";  // orange — warn
            return Theme.textStrong;               // normal drain
        }
        return Theme.text;  // idle / not charging — dimmer
    }
    required property var clock
    required property var updateCenterModel
    required property var networkModel
    required property var controlsModel
    required property var bluetoothModel
    required property var controlCenterModel
    required property var panelSettingsModel
    required property var powerModel
    required property var powerMenuModel
    required property var rustdeskModel
    required property bool primaryPanel
    property bool themeReady: false

    implicitHeight: Theme.panelHeight
    color: "transparent"
    exclusiveZone: Theme.panelHeight
    aboveWindows: root.state.fullscreenMonitorIndexes.indexOf(
        root.state.screenIndex(root.screen)) === -1

    anchors {
        top: true
        left: true
        right: true
    }

    Rectangle {
        id: island

        anchors.fill: parent
        anchors.leftMargin: Theme.panelEdgeMargin
        anchors.rightMargin: Theme.panelEdgeMargin
        anchors.topMargin: Theme.panelMargin
        anchors.bottomMargin: Theme.panelMargin
        opacity: root.themeReady ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        color: Theme.barBackground
        border.color: "transparent"
        border.width: 0
        radius: Theme.barRadius
        antialiasing: false


        MouseArea {
            anchors.fill: parent
            onClicked: root.popupRequested(root, "")
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.panelGap
            anchors.rightMargin: Theme.panelGap
            spacing: Theme.panelGap

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0

                RowLayout {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width)
                    height: parent.height
                    spacing: Theme.panelGap

                    LogoButton {
                        id: logoButton
                        onActivated: {
                            root.popupRequested(root, "controlcenter");
                            root.controlCenterModel.toggle();
                        }
                    }

                    PanelPill {
                        visible: root.panelSettingsModel.widgetEnabled("workspaces")
                        Layout.preferredWidth: workspaceRow.implicitWidth + 8
                        Layout.preferredHeight: Theme.pillHeight

                        RowLayout {
                            id: workspaceRow

                            anchors.centerIn: parent
                            spacing: 1

                            Repeater {
                                model: root.state.workspaceIndexes(root.screen)

                                delegate: WorkspaceButton {
                                    required property int modelData

                                    label: root.state.workspaceNames[modelData]
                                    selected: modelData === root.state.currentWorkspaceForScreen(root.screen)
                                    occupied: root.state.workspaceOccupied(modelData)
                                    onClicked: root.state.switchWorkspaceForScreen(root.screen, modelData)
                                }
                            }
                        }
                    }

                    PanelPill {
                        Layout.preferredWidth: Math.min(activeTitle.implicitWidth + Theme.pillHorizontalPadding * 2, 260)
                        Layout.preferredHeight: Theme.pillHeight
                        outlined: true

                        Item {
                            id: titleViewport

                            property real titleOffset: 0
                            readonly property real titleStartOffset: Math.min(
                                0, titleViewport.width - activeTitle.implicitWidth)

                            anchors.fill: parent
                            anchors.leftMargin: Theme.pillHorizontalPadding
                            anchors.rightMargin: Theme.pillHorizontalPadding
                            clip: true

                            UiText {
                                id: activeTitle

                                x: titleViewport.titleOffset
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.reducedMotion ? titleViewport.width
                                    : Math.max(titleViewport.width, implicitWidth)
                                text: root.state.activeWindowTitle
                                color: Theme.text
                                elide: Theme.reducedMotion ? Text.ElideRight : Text.ElideNone
                                onTextChanged: {
                                    const shouldScroll = !Theme.reducedMotion
                                        && titleViewport.width > 0
                                        && implicitWidth > titleViewport.width;
                                    titleViewport.titleOffset = shouldScroll
                                        ? titleViewport.titleStartOffset : 0;
                                    if (shouldScroll) titleScroll.restart();
                                    else titleScroll.stop();
                                }
                            }

                            SequentialAnimation {
                                id: titleScroll

                                running: !Theme.reducedMotion && titleViewport.width > 0
                                    && activeTitle.implicitWidth > titleViewport.width

                                onRunningChanged: titleViewport.titleOffset = running
                                    ? titleViewport.titleStartOffset : 0

                                PropertyAction {
                                    target: titleViewport
                                    property: "titleOffset"
                                    value: titleViewport.titleStartOffset
                                }
                                PauseAnimation { duration: 800 }

                                NumberAnimation {
                                    target: titleViewport
                                    property: "titleOffset"
                                    to: 0
                                    duration: Math.min(6000, Math.max(1400,
                                        (activeTitle.implicitWidth - titleViewport.width) * 16))
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }
                    }

                }
            }

            PanelPill {
                Layout.preferredWidth: clockLabel.implicitWidth + Theme.pillHorizontalPadding * 2
                Layout.preferredHeight: Theme.pillHeight
                outlined: true

                UiText {
                    id: clockLabel

                    anchors.centerIn: parent
                    text: root.clock.panelText
                    color: Theme.textStrong
                    font.bold: true
                }
            }

            UtilityWidgetButton {
                objectName: "calendarIndicator"
                visible: root.panelSettingsModel.widgetEnabled("calendar")
                kind: "calendar"
                label: "Calendar"
                onActivated: root.popupRequested(root, "calendar")
            }
            UtilityWidgetButton {
                objectName: "weatherIndicator"
                visible: root.panelSettingsModel.widgetEnabled("weather")
                kind: "weather"
                label: "Weather"
                onActivated: root.popupRequested(root, "weather")
            }

            ShellButton {
                id: updateCenterIndicator
                objectName: "updateCenterIndicator"
                visible: root.updateCenterModel.shouldShow()
                leadingIcon: "../assets/update-center/dwm-update-center.png"
                leadingIconSize: Theme.scaledSize(14)
                label: root.updateCenterModel.totalUpdates > 0
                    ? root.updateCenterModel.totalUpdates.toString() : ""
                labelSpacing: 4
                accessibleDescription: root.updateCenterModel.totalUpdates > 0
                    ? root.updateCenterModel.totalUpdates.toString() + " updates available"
                    : "Updates are current"
                onActivated: root.popupRequested(root, "updatecenter")
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0

                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.panelGap

                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: root.state.statusSegments

                        delegate: PanelPill {
                            required property string modelData
                            Layout.preferredWidth: statusLabel.implicitWidth + Theme.pillHorizontalPadding * 2
                            Layout.preferredHeight: Theme.pillHeight
                            outlined: true

                            UiText {
                                id: statusLabel
                                anchors.centerIn: parent
                                text: parent.modelData
                                color: Theme.text
                            }
                        }
                    }

                    RunningAppsArea { desktopState: root.state }

                    Loader {
                        active: root.primaryPanel
                        sourceComponent: TrayArea {}
                    }

                    ScreenshotButton {
                        id: screenshotButton
                    }

                    PanelPill {
                        id: keyboardPill
                        visible: root.panelSettingsModel.widgetEnabled("keyboard-layout")
                            && root.state.keyboardGroupCount > 1
                        Layout.preferredWidth: keyboardLabel.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        hovered: keyboardMouse.containsMouse

                        UiText {
                            id: keyboardLabel
                            anchors.centerIn: parent
                            text: root.state.keyboardLabel(root.state.keyboardGroup)
                            color: Theme.textStrong
                            font.pixelSize: Theme.panelFontSize
                        }

                        MouseArea {
                            id: keyboardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    root.settingsSectionRequested(root, "input");
                                } else if (mouse.button === Qt.MiddleButton) {
                                    root.state.setKeyboardLayout(0);
                                } else {
                                    root.state.cycleKeyboardLayout(1);
                                }
                            }
                            onWheel: function(wheel) {
                                root.state.wheelKeyboardLayout(wheel.angleDelta.y);
                                wheel.accepted = true;
                            }
                        }
                    }

                    PanelPill {
                        id: batteryPill
                        visible: root.powerModel.batteryAvailable
                        Layout.preferredWidth: batteryRow.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.batteryOpen
                        hovered: batteryMouse.containsMouse

                        RowLayout {
                            id: batteryRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            // Plug icon when on AC + both idle
                            IconText {
                                visible: root.showPlugIcon
                                text: String.fromCodePoint(0xF0A9C)
                                color: Theme.textStrong
                                font.pixelSize: Theme.scaledFontSize(14 * 1.1, 8)
                            }

                            // BAT0 icon + percent (hidden when plug icon shows)
                            IconText {
                                visible: !root.showPlugIcon
                                text: root.hasDualBattery
                                    ? root.batteryIcon(root.bat0Percent, root.bat0Status)
                                    : root.batteryIcon(root.powerModel.batteryPercent, root.powerModel.batteryStatus)
                                color: root.hasDualBattery ? root.batteryColor(root.bat0Status, root.bat0Percent) : Theme.textStrong
                                font.pixelSize: Theme.scaledFontSize(14 * 1.1, 8)
                            }
                            UiText {
                                visible: !root.showPlugIcon
                                text: root.hasDualBattery ? root.bat0Percent + "%" : root.powerModel.batteryPercent.toString() + "%"
                                color: root.hasDualBattery ? root.batteryColor(root.bat0Status, root.bat0Percent) : Theme.textStrong
                                font.pixelSize: Theme.panelFontSize
                            }

                            // BAT1 icon + percent (only on dual battery, hidden when plug)
                            IconText {
                                visible: root.hasDualBattery && !root.showPlugIcon
                                text: root.batteryIcon(root.bat1Percent, root.bat1Status)
                                color: root.batteryColor(root.bat1Status, root.bat1Percent)
                                font.pixelSize: Theme.scaledFontSize(14 * 1.1, 8)
                            }
                            UiText {
                                visible: root.hasDualBattery && !root.showPlugIcon
                                text: root.bat1Percent + "%"
                                color: root.batteryColor(root.bat1Status, root.bat1Percent)
                                font.pixelSize: Theme.panelFontSize
                            }
                        }

                        MouseArea {
                            id: batteryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.popupRequested(root, "battery")
                        }
                    }

                    PanelPill {
                        visible: true
                        Layout.preferredWidth: displayIcon.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.displayOpen
                        hovered: displayMouse.containsMouse

                        IconText {
                            id: displayIcon
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0379)
                            color: Theme.textStrong
                            font.pixelSize: Theme.scaledFontSize(14 * 1.2, 8)
                        }

                        MouseArea {
                            id: displayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.popupRequested(root, "display")
                        }
                    }

                    PanelPill {
                        visible: true
                        Layout.preferredWidth: systemIcon.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.systemOpen
                        hovered: systemMouse.containsMouse

                        IconText {
                            id: systemIcon
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF029A)
                            color: Theme.textStrong
                            font.pixelSize: Theme.scaledFontSize(14 * 1.2, 8)
                        }

                        MouseArea {
                            id: systemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.popupRequested(root, "system")
                        }
                    }

                    PanelPill {
                        visible: root.vpnAvailable
                        Layout.preferredWidth: vpnIcon.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.vpnOpen
                        hovered: vpnMouse.containsMouse

                        IconText {
                            id: vpnIcon
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0582)
                            color: Theme.textStrong
                            font.pixelSize: Theme.scaledFontSize(14 * 1.2, 8)
                        }

                        MouseArea {
                            id: vpnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.popupRequested(root, "vpn")
                        }
                    }

                    PanelPill {
                        id: rustdeskPill
                        visible: true
                        Layout.preferredWidth: rustdeskIcon.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.rustdeskOpen || root.rustdeskModel.connected
                        hovered: rustdeskMouse.containsMouse

                        Image {
                            id: rustdeskIcon
                            anchors.centerIn: parent
                            source: "../assets/rustdesk-logo.svg"
                            sourceSize.width: Theme.scaledFontSize(14 * 1.1, 8)
                            sourceSize.height: Theme.scaledFontSize(14 * 1.1, 8)
                            width: sourceSize.width
                            height: sourceSize.height
                            // Simple color via opacity - theme-aware SVG with currentColor
                            opacity: root.rustdeskModel.connected ? 1.0 : 0.85
                        }

                        // Color indicator rect behind icon when connected
                        Rectangle {
                            anchors.centerIn: rustdeskIcon
                            width: rustdeskIcon.width * 1.3
                            height: rustdeskIcon.height * 1.3
                            radius: width / 2
                            color: Theme.accent
                            opacity: root.rustdeskModel.connected ? 0.2 : 0
                            z: -1
                        }

                        MouseArea {
                            id: rustdeskMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.popupRequested(root, "rustdesk")
                        }
                    }

                    PanelPill {
                        visible: root.panelSettingsModel.widgetEnabled("bluetooth")
                        Layout.preferredWidth: bluetoothRow.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.bluetoothModel.visible
                        hovered: bluetoothMouse.containsMouse

                        RowLayout {
                            id: bluetoothRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            IconText {
                                text: "󰂯"
                                color: Theme.textStrong
                                font.pixelSize: Theme.scaledFontSize(14 * 0.9, 8)
                            }
                        }

                        MouseArea {
                            id: bluetoothMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.popupRequested(root, "bluetooth");
                                root.bluetoothModel.toggle();
                            }
                        }
                    }

                    PanelPill {
                        visible: root.panelSettingsModel.widgetEnabled("network")
                        Layout.preferredWidth: networkRow.implicitWidth + Theme.networkWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.networkModel.visible
                        hovered: networkMouse.containsMouse

                        RowLayout {
                            id: networkRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            IconText {
                                text: root.networkModel.statusText.indexOf("offline") >= 0
                                    || root.networkModel.statusText.indexOf("unavailable") >= 0 ? "󰤭" : "󰤨"
                                color: Theme.textStrong
                                font.pixelSize: Theme.scaledFontSize(14 * 1.2, 8)
                            }
                        }

                        MouseArea {
                            id: networkMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.popupRequested(root, "network");
                                root.networkModel.toggle();
                            }
                        }
                    }

                    PanelPill {
                        visible: root.panelSettingsModel.widgetEnabled("volume")
                        Layout.preferredWidth: volumeRow.implicitWidth + Theme.compactWidgetHorizontalPadding * 2
                        Layout.preferredHeight: Theme.compactWidgetSize
                        active: root.controlsModel.visible
                        hovered: controlsMouse.containsMouse

                        RowLayout {
                            id: volumeRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            IconText {
                                text: root.controlsModel.volumeMuted ? "󰝟" : "󰕾"
                                color: Theme.textStrong
                                font.pixelSize: Theme.scaledFontSize(14 * 1.5, 8)
                            }

                            UiText {
                                visible: root.controlsModel.volumeText !== "VOL unavailable"
                                text: root.controlsModel.volumePercent.toString() + "%"
                                color: Theme.textStrong
                                font.pixelSize: Theme.panelFontSize
                            }
                        }

                        MouseArea {
                            id: controlsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.popupRequested(root, "controls");
                                root.controlsModel.toggle();
                            }
                            onWheel: function(wheel) {
                                if (wheel.angleDelta.y > 0) {
                                    root.controlsModel.volumeUp();
                                } else if (wheel.angleDelta.y < 0) {
                                    root.controlsModel.volumeDown();
                                }
                                wheel.accepted = true;
                            }
                        }
                    }

                    PanelPill {
                        visible: root.panelSettingsModel.widgetEnabled("power")
                        Layout.preferredWidth: Theme.pillHeight
                        Layout.preferredHeight: Theme.pillHeight
                        active: root.powerMenuModel.visible
                        hovered: powerMouse.containsMouse

                        IconText {
                            anchors.centerIn: parent
                            text: "󰐥"
                            color: Theme.textStrong
                            font.pixelSize: Theme.scaledFontSize(14 * 1.08, 8)
                        }

                        MouseArea {
                            id: powerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.popupRequested(root, "power");
                                root.powerMenuModel.toggle("panel");
                            }
                        }
                    }
                }
            }
        }
    }

    PanelTooltip {
        visible: logoButton.hovered
        anchorWindow: root
        anchorItem: logoButton
        label: "Control Center"
        anchorY: Theme.panelHeight + Theme.spacingMd
    }

    PanelTooltip {
        visible: root.powerModel.batteryAvailable && batteryMouse.containsMouse
        anchorWindow: root
        anchorItem: batteryPill
        label: root.dualBatteryLabel
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: keyboardPill.visible && keyboardMouse.containsMouse
        anchorWindow: root
        anchorItem: keyboardMouse
        label: root.state.keyboardSummary() + " - click: next layout, right-click: input settings"
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: bluetoothMouse.containsMouse
        anchorWindow: root
        anchorItem: bluetoothMouse
        label: root.bluetoothModel.statusText
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: networkMouse.containsMouse
        anchorWindow: root
        anchorItem: networkMouse
        label: root.networkModel.statusText
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: controlsMouse.containsMouse
        anchorWindow: root
        anchorItem: controlsMouse
        label: root.controlsModel.volumeDisplayText
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: powerMouse.containsMouse
        anchorWindow: root
        anchorItem: powerMouse
        label: "Power"
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: screenshotButton.hovered
        anchorWindow: root
        anchorItem: screenshotButton
        label: "Screenshot to clipboard (Super+Ctrl+P)"
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }

    PanelTooltip {
        visible: rustdeskMouse.containsMouse && !root.rustdeskOpen
        anchorWindow: root
        anchorItem: rustdeskPill
        label: root.rustdeskModel.connected 
            ? ("Connected: " + root.rustdeskModel.remoteUser)
            : "RustDesk"
        anchorY: Theme.panelHeight + Theme.spacingMd
        rightAligned: true
    }
}
