import QtQuick
import QtQuick.Effects
import qs.core

// The real RustDesk mark (white SVG) recoloured to a theme colour.
Item {
    id: root

    property color color: Theme.textStrong
    property int size: Theme.scaledFontSize(14 * 1.2, 8)

    implicitWidth: size
    implicitHeight: size

    Image {
        id: source

        anchors.fill: parent
        source: "../assets/rustdesk-logo.svg"
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        visible: false
        smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: source
        colorization: 1.0
        colorizationColor: root.color
    }
}
