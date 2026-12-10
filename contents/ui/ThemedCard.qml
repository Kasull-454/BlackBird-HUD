import QtQuick
import org.kde.ksvg as KSvg
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// A card (media, devices, print queue, notifications) drawn with the Plasma style's own
// frame SVG, and its list highlight on hover
Item {
    id: card

    // Shows the style's hover highlight over the card
    property bool hovered: false
    // A critical notification: outlined in the colour scheme's negative colour
    property bool negative: false

    KSvg.FrameSvgItem {
        id: frame
        z: -2
        anchors.fill: parent
        imagePath: "widgets/frame"
        prefix: ["raised", "plain"]
    }

    PlasmaExtras.Highlight {
        z: -1
        anchors.fill: parent
        hovered: true
        opacity: card.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    Rectangle {
        z: -1
        anchors.fill: parent
        visible: card.negative
        color: "transparent"
        radius: Kirigami.Units.cornerRadius
        border.width: 1
        border.color: Kirigami.Theme.negativeTextColor
    }
}
