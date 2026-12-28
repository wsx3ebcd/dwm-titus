import QtQuick
import QtQuick.Layouts
import qs.core

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root
    required property var model
    required property var panelWindow
    visible: root.model.visible && root.panelWindow !== null
    targetWindow: root.panelWindow
    popupWidth: Theme.scaledSize(460)
    popupHeight: (root.showCard ? card.implicitHeight : weatherColumn.implicitHeight) + Theme.popupPadding * 2
    popupX: panelWindow ? (panelWindow.width - popupWidth) / 2 : 0
    property string draftLocation: ""
    property string draftUnit: "c"
    property bool editing: false
    readonly property bool showCard: root.model.weather !== null && !root.editing
    readonly property string unitSuffix: root.model.unit === "c" ? "\u00b0C" : "\u00b0F"
    // Nerd Font Material Design weather glyphs, chosen from the wttr.in condition code.
    function glyph(code) {
        const c = parseInt(code);
        let cp = 0xF0590; // cloudy
        if (c === 113) cp = 0xF0599;
        else if (c === 116) cp = 0xF0595;
        else if ([143, 248, 260].indexOf(c) >= 0) cp = 0xF0591;
        else if ([200, 386, 389, 392, 395].indexOf(c) >= 0) cp = 0xF0593;
        else if ([179, 182, 185, 227, 230, 323, 326, 329, 332, 335, 338, 350, 368, 371, 374, 377].indexOf(c) >= 0) cp = 0xF0598;
        else if ([176, 263, 266, 293, 296, 353].indexOf(c) >= 0) cp = 0xF0597;
        else if ([299, 302, 305, 308, 311, 314, 317, 320, 356, 359].indexOf(c) >= 0) cp = 0xF0596;
        return String.fromCodePoint(cp);
    }
    function dayName(date) { return Qt.formatDate(new Date(date + "T12:00:00"), "dddd").toUpperCase(); }
    onDismissed: root.model.close()
    function synchronize() { root.draftLocation = root.model.location; root.draftUnit = root.model.unit; }
    onVisibleChanged: if (visible) { root.editing = false; root.synchronize(); Qt.callLater(function() { if (!root.showCard) city.forceActiveFocus(); }); }
    Connections {
        target: root.model
        function onLocationChanged() { root.synchronize(); }
        function onUnitChanged() { root.synchronize(); }
        function onWeatherChanged() { root.editing = false; }
    }
    ShellSurface {
        id: weatherSurface
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) { root.model.close(); event.accepted = true; } }
        ColumnLayout {
            id: weatherColumn
            visible: !root.showCard
            anchors.fill: parent
            spacing: Theme.spacingSm
            SectionLabel { label: "Weather / wttr.in" }
            UiText {
                Layout.fillWidth: true
                text: "Enter a city and fetch to send it to wttr.in. There are no automatic requests or location detection."
                color: Theme.menuMutedText
                wrapMode: Text.WordWrap
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.controlHeight
                color: Theme.controlNormalFill
                border.color: city.activeFocus ? Theme.controlFocusBorder : Theme.controlNormalBorder
                border.width: Theme.controlBorderWidth
                radius: Theme.controlRadius
                // Clicking anywhere on the box gives the input keyboard focus.
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    onClicked: city.forceActiveFocus()
                }
                UiText {
                    anchors.fill: parent; anchors.leftMargin: Theme.spacingSm
                    verticalAlignment: Text.AlignVCenter
                    visible: city.text.length === 0 && !city.activeFocus
                    text: "City, e.g. Jaipur"
                    color: Theme.menuMutedText
                }
                TextInput {
                    id: city
                    objectName: "weatherCity"
                    anchors.fill: parent; anchors.margins: Theme.spacingSm
                    color: Theme.menuText; font.family: Theme.fontFamily; font.pixelSize: Theme.inputFontSize
                    verticalAlignment: TextInput.AlignVCenter
                    text: root.draftLocation
                    clip: true
                    focus: true
                    activeFocusOnPress: true
                    selectByMouse: true
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.accentText
                    readOnly: root.model.busy
                    maximumLength: 120
                    Accessible.name: "Weather city"
                    onTextEdited: root.draftLocation = text
                    onAccepted: if (!root.model.busy && text.trim()) root.model.fetch(root.draftLocation, root.draftUnit)
                }
            }
            RowLayout {
                ShellButton { label: "Celsius"; primary: root.draftUnit === "c"; onActivated: root.draftUnit = "c" }
                ShellButton { label: "Fahrenheit"; primary: root.draftUnit === "f"; onActivated: root.draftUnit = "f" }
                ShellButton {
                    label: root.model.busy ? "Fetching..." : "Fetch"
                    enabled: !root.model.busy && root.draftLocation.trim().length > 0
                    onActivated: root.model.fetch(root.draftLocation, root.draftUnit)
                }
            }
            UiText { Layout.fillWidth: true; visible: text.length > 0; text: root.model.message; color: Theme.warning; wrapMode: Text.WordWrap }
            UiText {
                Layout.fillWidth: true
                text: root.model.fetched > 0 ? "Saved report / fetched " + Qt.formatDateTime(new Date(root.model.fetched * 1000), "ddd dd MMM h:mm AP") : "No saved report. Fetch when you want fresh conditions."
                color: Theme.menuMutedText
                wrapMode: Text.WordWrap
            }
        }
        ColumnLayout {
            id: card
            visible: root.showCard
            anchors.fill: parent
            spacing: Theme.spacingXxl
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingHuge
                IconText {
                    text: root.showCard ? root.glyph(root.model.weather.code) : ""
                    color: Theme.menuText
                    font.pixelSize: Theme.scaledSize(52)
                }
                Row {
                    spacing: Theme.spacingSm
                    UiText {
                        text: root.showCard ? root.model.weather.temperature : ""
                        color: Theme.menuText
                        font.pixelSize: Theme.scaledSize(60)
                        font.bold: true
                    }
                    UiText {
                        text: root.unitSuffix
                        color: Theme.menuMutedText
                        font.pixelSize: Theme.fontTitleSize
                        anchors.top: parent.top
                        anchors.topMargin: Theme.spacingLg
                    }
                }
                Item { Layout.fillWidth: true }
                ColumnLayout {
                    spacing: Theme.spacingMd
                    RowLayout {
                        spacing: Theme.spacingMd
                        IconText { text: "\uf041"; color: Theme.menuMutedText; font.pixelSize: Theme.fontBodySize }
                        UiText {
                            Layout.fillWidth: true
                            text: root.model.location.toUpperCase()
                            textFormat: Text.PlainText
                            color: Theme.menuMutedText
                            font.letterSpacing: Theme.scaledSize(2)
                            elide: Text.ElideRight
                            Layout.maximumWidth: Theme.scaledSize(180)
                        }
                        IconButton {
                            icon: "\uf040"
                            accessibleDescription: "Change location"
                            onClicked: { root.editing = true; Qt.callLater(function() { city.forceActiveFocus(); }); }
                        }
                    }
                    RowLayout {
                        spacing: Theme.spacingXxxl
                        Repeater {
                            model: root.showCard ? [
                                { label: "FEELS", value: root.model.weather.feels + root.unitSuffix },
                                { label: "WIND", value: root.model.weather.wind + (root.model.unit === "c" ? " km/h" : " mph") },
                                { label: "HUMID", value: root.model.weather.humidity + "%" }
                            ] : []
                            delegate: ColumnLayout {
                                id: stat
                                required property var modelData
                                spacing: Theme.spacingXxs
                                UiText { text: stat.modelData.label; color: Theme.menuMutedText; font.pixelSize: Theme.fontBodySmallSize; font.letterSpacing: Theme.scaledSize(1) }
                                UiText { text: stat.modelData.value; color: Theme.menuText; font.pixelSize: Theme.fontSubtitleSize }
                            }
                        }
                    }
                }
            }
            PanelSeparator {}
            RowLayout {
                Layout.fillWidth: true
                visible: forecastRepeater.count > 0
                Repeater {
                    id: forecastRepeater
                    model: root.showCard && root.model.weather.forecast ? root.model.weather.forecast : []
                    delegate: RowLayout {
                        id: day
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: Theme.spacingLg
                        Item { Layout.fillWidth: true }
                        IconText { text: root.glyph(day.modelData.code); color: Theme.menuText; font.pixelSize: Theme.scaledSize(24) }
                        ColumnLayout {
                            spacing: Theme.spacingXxs
                            UiText { text: root.dayName(day.modelData.date); color: Theme.menuMutedText; font.pixelSize: Theme.fontBodySmallSize; font.letterSpacing: Theme.scaledSize(1) }
                            Row {
                                spacing: Theme.spacingMd
                                UiText { text: day.modelData.max + "\u00b0"; color: Theme.menuText }
                                UiText { text: day.modelData.min + "\u00b0"; color: Theme.menuMutedText }
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }
                }
            }
        }
    }
}
