import QtQuick
import QtQuick.Layouts
import qs.core

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root
    required property var model
    required property var panelWindow

    readonly property string iconPrev: String.fromCodePoint(0xF053)
    readonly property string iconNext: String.fromCodePoint(0xF054)
    readonly property string iconToday: String.fromCodePoint(0xF00F5)
    readonly property bool showWeekNumbers: true

    visible: root.model.visible && root.panelWindow !== null
    targetWindow: root.panelWindow
    popupWidth: panelWindow ? Math.min(Theme.scaledSize(360), panelWindow.width) : Theme.scaledSize(360)
    popupHeight: calendarColumn.implicitHeight + Theme.popupPadding * 2
    popupX: panelWindow ? (panelWindow.width - popupWidth) / 2 : 0
    onDismissed: root.model.close()
    onVisibleChanged: if (visible) Qt.callLater(function() { card.forceActiveFocus(); })

    ShellSurface {
        id: card
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) root.model.close();
            else if (event.key === Qt.Key_Left) root.model.changeMonth(-1);
            else if (event.key === Qt.Key_Right) root.model.changeMonth(1);
            else return;
            event.accepted = true;
        }

        ColumnLayout {
            id: calendarColumn
            anchors.fill: parent
            spacing: Theme.popupSpacing

            // Time and full date. Updates only while the panel is open (it is not built otherwise).
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.compactSpacing

                Text {
                    text: root.model.timeText
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaledSize(28)
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: root.model.dateText
                    color: Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.panelFontSize
                    elide: Text.ElideRight
                }
            }

            PanelSeparator {}

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                Text {
                    Layout.fillWidth: true
                    text: root.model.monthTitle.toUpperCase()
                    color: Theme.menuMutedText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBodySmallSize
                    font.bold: true
                    font.letterSpacing: Theme.panelMetaLetterSpacing
                }

                IconButton { icon: root.iconPrev; accessibleDescription: "Previous month"; onClicked: root.model.changeMonth(-1) }
                IconButton { icon: root.iconToday; accessibleDescription: "Jump to today"; onClicked: root.model.today() }
                IconButton { icon: root.iconNext; accessibleDescription: "Next month"; onClicked: root.model.changeMonth(1) }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.showWeekNumbers ? 8 : 7
                rowSpacing: Theme.spacingXs
                columnSpacing: Theme.spacingXs

                Text {
                    visible: root.showWeekNumbers
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    horizontalAlignment: Text.AlignHCenter
                    text: "WK"
                    color: Theme.menuMutedText
                    opacity: 0.6
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontCaptionSize
                    font.bold: true
                }

                Repeater {
                    model: ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
                    delegate: Text {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.menuMutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontCaptionSize
                        font.bold: true
                        font.letterSpacing: Theme.panelMetaLetterSpacing
                    }
                }

                Repeater {
                    model: root.showWeekNumbers ? 48 : 42
                    delegate: Item {
                        id: cell
                        required property int index
                        readonly property int stride: root.showWeekNumbers ? 8 : 7
                        readonly property bool weekCell: root.showWeekNumbers && index % 8 === 0
                        readonly property int row: Math.floor(index / stride)
                        readonly property var day: weekCell ? null
                            : root.model.days[row * 7 + index % stride - (root.showWeekNumbers ? 1 : 0)]
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.controlHeight

                        Rectangle {
                            anchors.fill: parent
                            visible: cell.day !== null && cell.day.today
                            color: Theme.accent
                            radius: Theme.controlRadius
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cell.weekCell ? String(root.model.weekNumbers[cell.row])
                                : String(cell.day.day)
                            color: cell.weekCell ? Theme.menuMutedText
                                : cell.day.today ? Theme.accentText
                                : cell.day.current ? Theme.menuText : Theme.menuMutedText
                            opacity: cell.weekCell ? 0.6 : cell.day.current ? 1 : 0.5
                            font.family: Theme.fontFamily
                            font.pixelSize: cell.weekCell ? Theme.fontCaptionSize : Theme.panelFontSize
                            font.bold: !cell.weekCell && cell.day.today
                        }
                    }
                }
            }

            PanelSeparator {}

            // World clock: two zones, set in CalendarModel.zones.
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                Repeater {
                    model: root.model.zones
                    delegate: ColumnLayout {
                        id: zoneItem
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: Theme.compactSpacing

                        Text {
                            Layout.fillWidth: true
                            text: zoneItem.modelData.split("/").pop().replace(/_/g, " ").toUpperCase()
                            color: Theme.menuMutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontCaptionSize
                            font.bold: true
                            font.letterSpacing: Theme.panelMetaLetterSpacing
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.model.zoneTimes[zoneItem.index] || "--"
                            color: Theme.textStrong
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.panelFontSize
                        }
                    }
                }
            }
        }
    }
}
