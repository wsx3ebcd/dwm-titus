import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root

    required property var networkModel
    required property var panelWindow

    readonly property int cardWidth: Theme.scaledSize(430)
    readonly property int maxCardHeight: panelWindow && panelWindow.screen
        ? panelWindow.screen.height - Theme.panelHeight - Theme.scaledSize(24) : Theme.scaledSize(680)

    // Nerd Font glyphs, built from code points so the file stays ASCII.
    readonly property string iconWifi: String.fromCodePoint(0xF0928)
    readonly property string iconWifiAlert: String.fromCodePoint(0xF092B)
    readonly property string iconWifiOff: String.fromCodePoint(0xF092D)
    readonly property string iconQr: String.fromCodePoint(0xF0432)
    readonly property string iconSpeed: String.fromCodePoint(0xF04C5)
    readonly property string iconOpen: String.fromCodePoint(0xF03CC)

    readonly property bool wifiOn: stats.radio === "enabled"
    readonly property bool connected: stats.connection.length > 0
    readonly property bool portal: stats.connectivity === "portal"
    readonly property string statusLabel: !connected ? "DISCONNECTED" : portal ? "SIGN-IN REQUIRED" : "CONNECTED"
    readonly property bool limited: portal || stats.connectivity === "limited"
    readonly property var wifiProfiles: networkModel.connections.filter(function(profile) {
        return profile.type === "802-11-wireless" || profile.type === "wifi";
    })
    readonly property string customDnsError: validateDns(customInput.text)

    property string note: ""
    property bool customOpen: false
    property bool availableOpen: false
    property string qrText: ""

    function dnsList(text) {
        return text.split(/[\s,]+/).filter(part => part.length > 0);
    }

    function validateDns(text) {
        const parts = dnsList(text);
        if (parts.length === 0 || parts.length > 3) return "Enter one to three IPv4 addresses";
        const octet = "(25[0-5]|2[0-4][0-9]|1?[0-9]{1,2})";
        const pattern = new RegExp("^" + octet + "(\\." + octet + "){3}$");
        for (const part of parts) {
            if (!pattern.test(part)) return "Not an IPv4 address: " + part;
        }
        return "";
    }

    function fmtBytes(value) {
        if (value < 0) return "--";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let amount = value;
        let unit = 0;
        while (amount >= 1024 && unit < units.length - 1) {
            amount /= 1024;
            unit++;
        }
        return amount.toFixed(unit === 0 || amount >= 100 ? 0 : 1) + " " + units[unit];
    }

    function fmtRate(value) {
        return value < 0 ? "--" : fmtBytes(value) + "/s";
    }

    function applyDns(servers) {
        if (actionProcess.running || !connected) return;
        root.note = "";
        actionProcess.command = ["sh", "-c",
            'nmcli connection modify "$1" ipv4.dns "$2" ipv4.ignore-auto-dns "$3" && nmcli connection up "$1"',
            "dwm-network-dns", stats.connection, servers, servers.length > 0 ? "yes" : "no"];
        actionProcess.running = true;
    }

    function selectDns(id) {
        if (id === "custom") {
            root.customOpen = !root.customOpen;
            if (root.customOpen) Qt.callLater(function() { customInput.forceActiveFocus(); });
            return;
        }
        root.customOpen = false;
        if (id === stats.dnsProvider) return;
        applyDns(id === "cloudflare" ? "1.1.1.1,1.0.0.1" : id === "google" ? "8.8.8.8,8.8.4.4" : "");
    }

    function showQr() {
        if (root.qrText.length > 0) {
            root.qrText = "";
            return;
        }
        if (!qrProcess.running) qrProcess.running = true;
    }

    visible: panelWindow !== null && panelWindow.screen !== null
        && networkModel.visible && !networkModel.promptVisible
    grabFocus: !networkModel.promptVisible
    targetWindow: panelWindow
    popupWidth: panelWindow ? Math.min(cardWidth, panelWindow.width) : cardWidth
    popupHeight: Math.min(maxCardHeight, contentColumn.implicitHeight + Theme.popupPadding * 2)
    popupX: panelWindow ? Math.max(0, panelWindow.width - popupWidth) : 0
    popupY: Theme.panelHeight
    onDismissed: networkModel.close()

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(function() {
                content.forceActiveFocus();
            });
        } else {
            root.qrText = "";
            root.note = "";
            root.customOpen = false;
        }
    }

    NetworkStats {
        id: stats

        active: root.visible
    }

    // Rerun the info read when the model's single nmcli monitor stream reports a change.
    Connections {
        target: root.networkModel
        enabled: root.visible

        function onConnectionsChanged() { stats.refreshInfo(); }
    }

    Process {
        id: actionProcess

        running: false
        stderr: StdioCollector {
            onStreamFinished: root.note = this.text.trim()
        }
        onExited: stats.refreshInfo()
    }

    Process {
        id: qrProcess

        command: ["sh", "-c", [
            'esc() { printf "%s" "$1" | sed \'s/[\\\\;,:"]/\\\\&/g\'; }',
            'ssid=$(nmcli -g 802-11-wireless.ssid connection show "$1")',
            'psk=$(nmcli -s -g 802-11-wireless-security.psk connection show "$1")',
            'if [ -n "$psk" ]; then data="WIFI:T:WPA;S:$(esc "$ssid");P:$(esc "$psk");;"; else data="WIFI:T:nopass;S:$(esc "$ssid");;"; fi',
            'printf "%s" "$data" | qrencode -t UTF8 -m 1'
        ].join("\n"), "dwm-network-qr", stats.connection]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.qrText = this.text.replace(/\n+$/, "")
        }
    }

    Process {
        id: speedProcess

        command: ["speedtest-cli", "--simple"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.note = this.text.trim().replace(/\n/g, "  ")
        }
    }

    ShellSurface {
        id: content

        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (root.networkModel.hiddenPromptVisible) {
                    root.networkModel.cancelHiddenPrompt();
                } else if (root.networkModel.wifiPasswordPromptVisible) {
                    root.networkModel.cancelWifiPasswordPrompt();
                } else {
                    root.networkModel.close();
                }
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: contentColumn

            anchors.fill: parent
            enabled: !root.networkModel.promptVisible
            spacing: Theme.popupSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                Text {
                    text: !root.wifiOn || !root.connected ? root.iconWifiOff
                        : root.limited ? root.iconWifiAlert : root.iconWifi
                    color: root.limited ? Theme.warning : Theme.textStrong
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.scaledSize(28)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.compactSpacing

                    Text {
                        Layout.fillWidth: true
                        text: root.connected ? stats.connection : root.wifiOn ? "Not connected" : "Wi-Fi off"
                        color: Theme.textStrong
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.titleFontSize
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.statusLabel
                        color: root.portal ? Theme.warning : Theme.menuMutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontCaptionSize
                        font.bold: true
                        font.letterSpacing: Theme.panelMetaLetterSpacing
                    }
                }

                IconButton {
                    visible: stats.hasQr && root.connected && root.wifiOn
                    icon: root.iconQr
                    accessibleDescription: "Show Wi-Fi QR code"
                    onClicked: root.showQr()
                }

                IconButton {
                    visible: stats.hasSpeed && root.connected
                    icon: root.iconSpeed
                    accessibleDescription: "Run speed test"
                    onClicked: {
                        if (speedProcess.running) return;
                        root.note = "Testing speed...";
                        speedProcess.running = true;
                    }
                }

                PanelToggleSwitch {
                    checked: root.wifiOn
                    busy: actionProcess.running
                    accessibleName: "Wi-Fi"
                    onToggled: {
                        actionProcess.command = ["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"];
                        actionProcess.running = true;
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.qrText.length > 0
                text: root.qrText
                color: Theme.textStrong
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.scaledSize(10)
                lineHeightMode: Text.FixedHeight
                lineHeight: Theme.scaledSize(10)
                horizontalAlignment: Text.AlignHCenter
            }

            Rectangle {
                Layout.fillWidth: true
                visible: root.portal
                implicitHeight: Theme.scaledSize(44)
                radius: Theme.controlRadius
                color: portalMouse.containsMouse ? Theme.controlHoverFill : Theme.controlNormalFill
                border.color: Theme.warning
                border.width: Theme.controlBorderWidth

                Text {
                    anchors.centerIn: parent
                    text: root.iconOpen + "  Open Captive Portal"
                    color: Theme.warning
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBodySize
                }

                MouseArea {
                    id: portalMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["xdg-open", "http://neverssl.com"])
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.portal
                text: "Sign in or accept this network's terms to access the internet."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.networkModel.message.length > 0 ? root.networkModel.message : root.note
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                wrapMode: Text.WordWrap
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.sectionSpacing
                rowSpacing: Theme.spacingSm

                Repeater {
                    model: [
                        { "label": "Ping", "value": stats.pingMs < 0 ? "--" : stats.pingMs.toFixed(stats.pingMs < 10 ? 1 : 0) + " ms" },
                        { "label": "Packet Loss", "value": stats.lossPercent < 0 ? "--" : stats.lossPercent + "%" },
                        { "label": "Receiving", "value": root.fmtRate(stats.rxRate) },
                        { "label": "Sending", "value": root.fmtRate(stats.txRate) },
                        { "label": "Downloaded", "value": root.fmtBytes(stats.rxTotal) },
                        { "label": "Uploaded", "value": root.fmtBytes(stats.txTotal) },
                        { "label": "IP Address", "value": stats.ip.length > 0 ? stats.ip : "--" },
                        { "label": "Gateway", "value": stats.gateway.length > 0 ? stats.gateway : "--" }
                    ]

                    delegate: RowLayout {
                        id: statRow

                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: Theme.rowSpacing

                        Text {
                            text: statRow.modelData.label
                            color: Theme.menuMutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.smallFontSize
                        }

                        Text {
                            Layout.fillWidth: true
                            text: statRow.modelData.value
                            color: Theme.textStrong
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.smallFontSize
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            PanelSeparator {}

            SectionLabel {
                label: "DNS Provider"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                Repeater {
                    model: [
                        { "id": "dhcp", "label": "DHCP" },
                        { "id": "cloudflare", "label": "Cloudflare" },
                        { "id": "google", "label": "Google" },
                        { "id": "custom", "label": "Custom" }
                    ]

                    delegate: Rectangle {
                        id: dnsButton

                        required property var modelData
                        readonly property bool selected: root.customOpen ? modelData.id === "custom"
                            : modelData.id === stats.dnsProvider
                        readonly property bool usable: root.connected && !actionProcess.running

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.scaledSize(34)
                        radius: Theme.controlRadius
                        opacity: usable ? 1 : 0.5
                        color: selected ? Theme.controlSelectedFill
                            : dnsMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent
                        border.color: selected ? Theme.controlSelectedBorder
                            : dnsMouse.containsMouse ? Theme.controlHoverBorder : Theme.controlNormalBorder
                        border.width: Theme.controlBorderWidth

                        Text {
                            anchors.centerIn: parent
                            text: dnsButton.modelData.label
                            color: dnsButton.selected ? Theme.controlSelectedText : Theme.controlNormalText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.smallFontSize
                        }

                        MouseArea {
                            id: dnsMouse

                            anchors.fill: parent
                            enabled: dnsButton.usable
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectDns(dnsButton.modelData.id)
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.connected
                text: "Current: " + (stats.dns.length > 0 && stats.ignoreAutoDns ? stats.dns.replace(/,/g, ", ") : "automatic (DHCP)")
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaptionSize
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.customOpen
                spacing: Theme.rowSpacing

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaledSize(34)
                    color: Theme.controlNormalFill
                    border.color: customInput.activeFocus ? Theme.controlFocusBorder : Theme.controlNormalBorder
                    border.width: Theme.controlBorderWidth
                    radius: Theme.controlRadius

                    TextInput {
                        id: customInput

                        anchors.fill: parent
                        anchors.leftMargin: Theme.rowSpacing
                        anchors.rightMargin: Theme.rowSpacing
                        color: Theme.textStrong
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.smallFontSize
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        onAccepted: if (root.customDnsError.length === 0) root.applyDns(root.dnsList(text).join(","))
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.rowSpacing
                        anchors.verticalCenter: parent.verticalCenter
                        visible: customInput.text.length === 0
                        text: "e.g. 9.9.9.9, 149.112.112.112"
                        color: Theme.placeholder
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.smallFontSize
                    }
                }

                ShellButton {
                    Layout.preferredHeight: Theme.scaledSize(34)
                    label: "Apply"
                    enabled: root.customDnsError.length === 0 && !actionProcess.running
                    onActivated: root.applyDns(root.dnsList(customInput.text).join(","))
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.customOpen && customInput.text.length > 0 && root.customDnsError.length > 0
                text: root.customDnsError
                color: Theme.danger
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaptionSize
            }

            PanelSeparator {}

            SectionLabel {
                label: "Known Networks"
            }

            Repeater {
                model: root.wifiProfiles

                delegate: Rectangle {
                    id: knownRow

                    required property var modelData
                    readonly property bool current: modelData.active

                    Layout.fillWidth: true
                    implicitHeight: Theme.scaledSize(48)
                    radius: Theme.controlRadius
                    color: current ? Theme.controlSelectedFill
                        : knownMouse.containsMouse ? Theme.controlHoverFill : Theme.transparent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.rowSpacing
                        anchors.rightMargin: Theme.rowSpacing
                        spacing: Theme.rowSpacing

                        Text {
                            text: knownRow.current && root.limited ? root.iconWifiAlert : root.iconWifi
                            color: knownRow.current && root.limited ? Theme.warning : Theme.textStrong
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.scaledSize(18)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.compactSpacing

                            Text {
                                Layout.fillWidth: true
                                text: knownRow.modelData.name
                                color: Theme.textStrong
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.panelFontSize
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: knownRow.current ? (root.portal ? "Sign-in required" : "Connected") : "Saved"
                                color: knownRow.current && root.portal ? Theme.warning : Theme.menuMutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.smallFontSize
                            }
                        }
                    }

                    MouseArea {
                        id: knownMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !knownRow.current && root.networkModel.actionsAvailable && !root.networkModel.busy
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.networkModel.connectProfile(knownRow.modelData)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.wifiProfiles.length === 0
                text: "No saved Wi-Fi networks"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                SectionLabel {
                    label: (root.availableOpen ? "v " : "> ") + "Available Networks"

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.availableOpen = !root.availableOpen;
                            if (root.availableOpen && !root.networkModel.busy) root.networkModel.refresh(true);
                        }
                    }
                }

                ShellButton {
                    visible: root.availableOpen
                    label: "Scan"
                    enabled: !root.networkModel.busy
                    onActivated: root.networkModel.refresh(true)
                }
            }

            ListView {
                id: wifiList

                Layout.fillWidth: true
                Layout.preferredHeight: root.availableOpen ? Math.min(Theme.scaledSize(220), Math.max(Theme.scaledSize(64), contentHeight)) : 0
                visible: root.availableOpen
                clip: true
                spacing: Theme.listSpacing
                model: root.availableOpen ? root.networkModel.wifiNetworks : []

                delegate: NetworkWifiRow {
                    required property int index
                    required property var modelData

                    width: ListView.view.width
                    network: modelData
                    selected: index === root.networkModel.selectedWifiIndex
                    busy: root.networkModel.busy
                    actionsEnabled: root.networkModel.actionsAvailable
                    delegated: !root.networkModel.supportsFixedWifiSecurity(modelData.security)
                    onSelectedRequested: root.networkModel.selectWifi(index)
                    onConnectRequested: network => {
                        root.networkModel.selectWifi(index);
                        root.networkModel.connectWifi(network);
                    }
                }

                footer: Item {
                    readonly property bool shown: root.networkModel.actionsAvailable
                        && root.networkModel.wifiDevices.length > 0

                    width: wifiList.width
                    height: shown ? hiddenRow.height + (root.networkModel.wifiNetworks.length > 0 ? Theme.listSpacing : 0) : 0
                    visible: shown

                    NetworkHiddenRow {
                        id: hiddenRow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        busy: root.networkModel.busy
                        actionsEnabled: root.networkModel.actionsAvailable
                        onJoinRequested: root.networkModel.openHiddenPrompt("panel")
                    }
                }
            }

            ShellButton {
                Layout.fillWidth: true
                Layout.preferredHeight: root.networkModel.editorAvailable ? 36 : 0
                visible: root.networkModel.editorAvailable
                label: "Edit Connections"
                compact: false
                onActivated: root.networkModel.openEditor()
            }
        }

        FloatingWindow {
            id: passwordPrompt

            property bool revealPassword: false

            title: "dwm network password"
            screen: root.panelWindow ? root.panelWindow.screen : null
            visible: root.networkModel.wifiPasswordPromptVisible
                && root.networkModel.wifiPasswordPromptOrigin === "panel"
            implicitWidth: Math.min(Theme.scaledSize(440), screen ? screen.width : Theme.scaledSize(440))
            implicitHeight: Math.min(Math.max(Theme.scaledSize(210),
                passwordColumn.implicitHeight + Theme.sectionSpacing * 2),
                screen ? screen.height : Theme.scaledSize(210))
            color: Theme.transparent

            onClosed: root.networkModel.cancelWifiPasswordPrompt()

            onVisibleChanged: {
                if (visible) {
                    revealPassword = false;
                    Qt.callLater(function() {
                        wifiPasswordInput.forceActiveFocus();
                    });
                } else if (root.visible) {
                    Qt.callLater(function() {
                        content.forceActiveFocus();
                    });
                }
            }

            Rectangle {
                anchors.fill: parent
                focus: true
                color: Theme.popupBackground
                border.color: Theme.popupBorder
                border.width: Theme.controlBorderWidth
                radius: Theme.radius

                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.networkModel.cancelWifiPasswordPrompt();
                        event.accepted = true;
                    }
                }

                Flickable {
                    id: passwordViewport
                    objectName: "passwordViewport"
                    anchors.fill: parent
                    anchors.margins: Theme.sectionSpacing
                    contentWidth: Math.max(width, Theme.scaledSize(440) - Theme.sectionSpacing * 2)
                    contentHeight: Math.max(height, passwordColumn.implicitHeight)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.AutoFlickIfNeeded

                    ColumnLayout {
                        id: passwordColumn
                        width: passwordViewport.contentWidth
                        height: passwordViewport.contentHeight
                        spacing: Theme.popupSpacing

                        Text {
                            Layout.fillWidth: true
                            text: {
                                const network = root.networkModel.selectedWifiNetwork();
                                return network ? "Connect to " + network.ssid : "Connect to Wi-Fi";
                            }
                            color: Theme.textStrong
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.titleFontSize
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Enter the network password."
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.smallFontSize
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Theme.scaledSize(44)
                            spacing: Theme.rowSpacing

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                color: Theme.controlNormalFill
                                border.color: wifiPasswordInput.activeFocus ? Theme.controlFocusBorder : Theme.controlNormalBorder
                                border.width: wifiPasswordInput.activeFocus
                                    ? Theme.controlFocusBorderWidth : Theme.controlBorderWidth
                                radius: Theme.radius

                                TextInput {
                                    id: wifiPasswordInput

                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.rowSpacing
                                    anchors.rightMargin: Theme.rowSpacing
                                    text: root.networkModel.wifiPassword
                                    echoMode: passwordPrompt.revealPassword ? TextInput.Normal : TextInput.Password
                                    color: Theme.textStrong
                                    selectionColor: Theme.accent
                                    selectedTextColor: Theme.accentText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.inputFontSize
                                    clip: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    enabled: !root.networkModel.busy

                                    onTextChanged: root.networkModel.wifiPassword = text
                                    Keys.onPressed: function(event) {
                                        if (event.key === Qt.Key_Escape) {
                                            root.networkModel.cancelWifiPasswordPrompt();
                                            event.accepted = true;
                                        }
                                    }
                                    onAccepted: {
                                        if (text.length > 0) {
                                            root.networkModel.connectSelectedWifi();
                                        }
                                    }
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.rowSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: wifiPasswordInput.text.length === 0
                                    text: "Password"
                                    color: Theme.placeholder
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.inputFontSize
                                }
                            }

                            ShellButton {
                                Layout.preferredWidth: Theme.scaledSize(62)
                                Layout.fillHeight: true
                                label: passwordPrompt.revealPassword ? "Hide" : "Show"
                                enabled: !root.networkModel.busy
                                onActivated: {
                                    passwordPrompt.revealPassword = !passwordPrompt.revealPassword;
                                    wifiPasswordInput.forceActiveFocus();
                                }
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.rowSpacing

                            Item {
                                Layout.fillWidth: true
                            }

                            ShellButton {
                                Layout.preferredWidth: implicitWidth
                                Layout.preferredHeight: Theme.buttonHeight
                                label: "Cancel"
                                enabled: !root.networkModel.busy
                                onActivated: root.networkModel.cancelWifiPasswordPrompt()
                            }

                            ShellButton {
                                Layout.preferredWidth: implicitWidth
                                Layout.preferredHeight: Theme.buttonHeight
                                label: "Connect"
                                enabled: !root.networkModel.busy && wifiPasswordInput.text.length > 0
                                onActivated: root.networkModel.connectSelectedWifi()
                            }
                        }
                    }

                }
            }
        }

        NetworkHiddenPrompt {
            networkModel: root.networkModel
            origin: "panel"
            screen: root.panelWindow ? root.panelWindow.screen : null
        }
    }
}
