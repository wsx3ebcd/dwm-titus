import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.core

// Media player card driven by MPRIS (event-driven; position is sampled only
// while a player is playing and the card is visible).
ColumnLayout {
    id: root

    property bool active: true
    property var chosen: null

    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = root.players;
        if (list.length === 0) return null;
        if (root.chosen && list.indexOf(root.chosen) >= 0) return root.chosen;
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying) return list[i];
        }
        return list[0];
    }
    readonly property int playerIndex: root.player ? root.players.indexOf(root.player) : -1
    readonly property real lengthSec: root.player && root.player.lengthSupported ? Math.max(0, root.player.length) : 0
    readonly property int artSize: Theme.scaledSize(72)

    function fmt(sec) {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }

    function cyclePlayer(step) {
        const n = root.players.length;
        if (n < 2) return;
        root.chosen = root.players[(root.playerIndex + step + n) % n];
    }

    spacing: Theme.popupSpacing

    Text {
        Layout.fillWidth: true
        visible: root.player === null
        text: "Nothing playing"
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.panelFontSize
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active && root.player !== null && root.player.isPlaying && root.player.positionSupported
        onTriggered: root.player.positionChanged()
    }

    Rectangle {
        Layout.fillWidth: true
        visible: root.player !== null
        implicitHeight: cardColumn.implicitHeight + Theme.popupSpacing * 2
        color: Theme.controlNormalFill
        radius: Theme.radius
        border.color: Theme.controlNormalBorder
        border.width: Theme.controlBorderWidth

        ColumnLayout {
            id: cardColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.popupSpacing
            spacing: Theme.popupSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.popupSpacing

                Rectangle {
                    Layout.preferredWidth: root.artSize
                    Layout.preferredHeight: root.artSize
                    radius: Theme.radius
                    color: Theme.surfaceHover
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "󰎆"
                        color: Theme.textMuted
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.scaledSize(28)
                    }

                    Image {
                        id: art

                        anchors.fill: parent
                        source: root.player ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: root.artSize * 2
                        sourceSize.height: root.artSize * 2
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.compactSpacing

                    Text {
                        Layout.fillWidth: true
                        text: root.player && root.player.trackTitle.length > 0 ? root.player.trackTitle : "Unknown title"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.panelFontSize
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.player ? root.player.trackArtist : ""
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.panelFontSize
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.player ? root.player.identity : ""
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.smallFontSize
                        elide: Text.ElideRight
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.lengthSec > 0
                spacing: Theme.rowSpacing

                Text {
                    Layout.preferredWidth: Theme.scaledSize(40)
                    text: root.fmt(seek.dragging ? seek.liveValue : (root.player ? root.player.position : 0))
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                }

                PanelSlider {
                    id: seek

                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.scaledSize(24)
                    minimum: 0
                    maximum: Math.max(1, root.lengthSec)
                    step: 5
                    value: root.player ? root.player.position : 0
                    enabled: root.player !== null && root.player.canSeek
                    onValueCommitted: v => {
                        if (root.player && root.player.canSeek) root.player.position = v;
                    }
                }

                Text {
                    Layout.preferredWidth: Theme.scaledSize(40)
                    text: root.fmt(root.lengthSec)
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                    horizontalAlignment: Text.AlignRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.popupSpacing

                Item { Layout.fillWidth: true }

                IconButton {
                    visible: root.player !== null && root.player.shuffleSupported
                    icon: "󰒟"
                    opacity: root.player && root.player.shuffle ? 1 : 0.5
                    accessibleDescription: "Shuffle"
                    onClicked: root.player.shuffle = !root.player.shuffle
                }

                IconButton {
                    icon: "󰒮"
                    opacity: root.player && root.player.canGoPrevious ? 1 : 0.4
                    accessibleDescription: "Previous"
                    onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                }

                Rectangle {
                    implicitWidth: Theme.scaledSize(44)
                    implicitHeight: Theme.scaledSize(44)
                    radius: width / 2
                    color: Theme.accent
                    opacity: playMouse.containsMouse ? 0.85 : 1
                    Accessible.role: Accessible.Button
                    Accessible.description: "Play or pause"

                    Text {
                        anchors.centerIn: parent
                        text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
                        color: Theme.accentText
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.scaledSize(22)
                    }

                    MouseArea {
                        id: playMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
                    }
                }

                IconButton {
                    icon: "󰒭"
                    opacity: root.player && root.player.canGoNext ? 1 : 0.4
                    accessibleDescription: "Next"
                    onClicked: if (root.player && root.player.canGoNext) root.player.next()
                }

                IconButton {
                    visible: root.player !== null && root.player.loopSupported
                    icon: root.player && root.player.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                    opacity: root.player && root.player.loopState !== MprisLoopState.None ? 1 : 0.5
                    accessibleDescription: "Loop"
                    onClicked: {
                        const s = root.player.loopState;
                        root.player.loopState = s === MprisLoopState.None ? MprisLoopState.Playlist
                            : s === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                visible: root.players.length > 1
                spacing: Theme.popupSpacing

                IconButton {
                    icon: "󰅁"
                    accessibleDescription: "Previous player"
                    onClicked: root.cyclePlayer(-1)
                }

                Text {
                    text: (root.playerIndex + 1) + " / " + root.players.length
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                }

                IconButton {
                    icon: "󰅂"
                    accessibleDescription: "Next player"
                    onClicked: root.cyclePlayer(1)
                }
            }
        }
    }
}
