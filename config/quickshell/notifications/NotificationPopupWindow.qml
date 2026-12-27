import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core

pragma ComponentBehavior: Bound

PopupWindow {
    id: root

    required property var notificationModel
    required property var panelWindow

    readonly property int popupWidth: Math.min(Theme.scaledSize(400),
        panelWindow ? Math.max(1, panelWindow.width) : Theme.scaledSize(400))
    readonly property int edgeMargin: 0

    visible: panelWindow !== null && panelWindow.screen !== null
        && stableModel.count > 0
    implicitWidth: popupWidth
    implicitHeight: Math.min(notificationsColumn.implicitHeight,
        panelWindow && panelWindow.screen
            ? Math.max(1, panelWindow.screen.height - Theme.panelHeight - edgeMargin) : 1)
    anchor.window: panelWindow
    anchor.rect.x: panelWindow ? Math.max(0, panelWindow.width - popupWidth - 2 / Theme.nativeScale) : 0
    anchor.rect.y: Theme.panelHeight + Theme.spacingXxs
    color: Theme.transparent

    // Stable ListModel that only appends/removes individual rows.
    // The Repeater tracks ListModel rows by index, so existing
    // delegates survive when a new notification is added.
    ListModel { id: stableModel }

    Connections {
        target: root.notificationModel
        function onNotificationsChanged() { root.syncModel(); }
    }
    Component.onCompleted: syncModel()

    function syncModel() {
        var source = root.notificationModel.notifications;
        // Build a set of current keys
        var sourceKeys = {};
        for (var i = 0; i < source.length; i++)
            sourceKeys[source[i].key] = source[i];

        // Remove items no longer in source (iterate backwards)
        for (var r = stableModel.count - 1; r >= 0; r--) {
            if (!sourceKeys[stableModel.get(r).key])
                stableModel.remove(r);
        }

        // Build set of existing keys in model
        var modelKeys = {};
        for (var m = 0; m < stableModel.count; m++)
            modelKeys[stableModel.get(m).key] = true;

        // Add new items at their source position
        for (var j = 0; j < source.length; j++) {
            if (!modelKeys[source[j].key]) {
                stableModel.insert(j, { key: source[j].key, itemIndex: j });
            }
        }
    }

    function sourceItem(key) {
        var source = root.notificationModel.notifications;
        for (var i = 0; i < source.length; i++) {
            if (source[i].key === key) return source[i];
        }
        return null;
    }

    Flickable {
        id: viewport
        objectName: "notificationViewport"
        anchors.fill: parent
        // One screen pixel more on the right: dwm's window border uses the last column.
        anchors.rightMargin: 1 / Theme.nativeScale
        contentWidth: width
        contentHeight: notificationsColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        onVisibleChanged: if (visible) contentY = 0

        ColumnLayout {
            id: notificationsColumn

            width: viewport.width
            spacing: Theme.spacingXxs

            Repeater {
                model: stableModel

                delegate: NotificationCard {
                    id: notificationCard

                    required property string key

                    readonly property var resolvedItem: root.sourceItem(notificationCard.key)
                    item: notificationCard.resolvedItem
                    visible: notificationCard.resolvedItem !== null
                    onDismiss: root.notificationModel.dismiss(notificationCard.key)
                    onExpired: root.notificationModel.expire(notificationCard.key)
                    onActionInvoked: identifier => root.notificationModel.invokeAction(notificationCard.key, identifier)
                }
            }
        }
    }
}