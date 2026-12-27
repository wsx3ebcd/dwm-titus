import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.core

Rectangle {
    id: root

    required property var item

    signal dismiss
    signal expired
    signal actionInvoked(string identifier)

    function startDismiss() {
        root.dismissing = true;
        root.shown = 0;
        dismissTimer.start();
    }

    Timer {
        id: dismissTimer
        interval: Theme.reducedMotion ? 0 : 120
        onTriggered: root.dismiss()
    }

    Layout.fillWidth: true
    Layout.preferredHeight: Math.max(Theme.scaledSize(82), content.implicitHeight + Theme.scaledSize(28))

    // Slide in from right, slide out to right.
    // ListModel keeps delegates stable so this only plays once per card.
    property real shown: 0
    property bool dismissing: false
    Component.onCompleted: shown = 1
    Behavior on shown {
        NumberAnimation { duration: Theme.reducedMotion ? 0 : 300; easing.type: Easing.OutQuad }
    }
    transform: Translate { x: (1 - root.shown) * 60 }
    opacity: shown
    radius: Theme.popupRadius
    color: item.urgency === NotificationUrgency.Critical ? Theme.dangerSurface : Theme.surface
    border.color: item.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.popupBorder
    border.width: Theme.popupBorderWidth

    property bool hovered: bodyMouse.containsMouse

    Timer {
        id: autoCloseTimer
        interval: Math.max(1, root.item.timeoutMs)
        running: root.item.timeoutMs > 0 && !root.hovered
        repeat: false
        onTriggered: root.startDismiss()
    }

    // Hovering pauses the timeout. The body is clickable when
    // the app sent a default action (e.g. open a URL).
    MouseArea {
        id: bodyMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.item.hasDefaultAction === true ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.item.hasDefaultAction === true)
                root.actionInvoked("default");
        }
    }

    RowLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Theme.scaledSize(14)
        spacing: Theme.spacingXxl

        Rectangle {
            Layout.preferredWidth: Theme.notificationAccentWidth
            Layout.fillHeight: true
            radius: Theme.notificationAccentRadius
            color: root.item.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.accent
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.tightSpacing

            Text {
                Layout.fillWidth: true
                text: root.item.appName
                color: root.item.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.menuActionText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaptionSize
                font.bold: true
                font.letterSpacing: 0.6
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.item.summary || root.item.urgencyName
                color: Theme.popupText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.bodyFontSize
                font.bold: true
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.item.body || ""
                color: Theme.menuText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                textFormat: Text.StyledText
                linkColor: Theme.accent
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            NotificationActions {
                Layout.topMargin: Theme.tightSpacing
                actions: root.item.actions || []
                critical: root.item.urgency === NotificationUrgency.Critical
                onInvoked: identifier => root.actionInvoked(identifier)
            }
        }

        CloseButton {
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
            onClicked: root.startDismiss()
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.scaledSize(4)
        width: Theme.scaledSize(32)
        height: 3
        radius: 1.5
        color: Theme.popupBorder
    }
}
