import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.core

PanelPill {
    id: root

    signal activated

    Layout.preferredWidth: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    hovered: logoMouse.containsMouse

    Image {
        id: logoSource

        anchors.centerIn: parent
        width: Theme.scaledSize(24)
        height: Theme.scaledSize(25.2)
        source: Qt.resolvedUrl("../assets/branding/rahuljangir-soft-notch-r-body.svg")
        sourceSize: Qt.size(96, 96)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        visible: false
    }

    MultiEffect {
        anchors.fill: logoSource
        source: logoSource
        colorization: 1.0
        colorizationColor: Theme.textStrong
        visible: logoSource.status === Image.Ready
    }

    Image {
        anchors.fill: logoSource
        source: Qt.resolvedUrl("../assets/branding/rahuljangir-soft-notch-r-leg.svg")
        sourceSize: Qt.size(96, 96)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        visible: logoSource.status === Image.Ready
    }

    UiText {
        anchors.centerIn: parent
        visible: logoSource.status === Image.Error
        text: "R"
        color: Theme.accent
        font.pixelSize: Theme.tinyFontSize
        font.bold: true
    }

    MouseArea {
        id: logoMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
