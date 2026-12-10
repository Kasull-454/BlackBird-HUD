import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// One quick-settings tile. The files in tiles/ wrap this with a Plasma backend.
// The tile is a real Plasma button, so its background, hover, focus and pressed (= on) look
// come from the Plasma style's widgets/button SVG.
// Click the tile to toggle; the optional chevron (or a right click) opens more options.
Item {
    id: tile

    property string iconName
    property string label
    // Unabbreviated name for the tooltip and screen readers
    property string fullLabel: label
    property string status
    property bool checked: false
    property bool available: true
    property bool hasDetails: false
    // When false the tile can't be toggled (e.g. Wi-Fi in airplane mode), but › still works
    property bool toggleEnabled: true
    property string detailsTooltip: i18n("More options")

    // How many tiles share this tile's row (set by the Controls tab): 1 = a whole row,
    // drawn as a wide bar; 4 = a quarter, icon and name only
    property int perRow: 3
    readonly property bool wide: perRow <= 1
    readonly property bool compact: perRow >= 4

    signal activated()
    signal detailsRequested()

    readonly property alias detailsButton: more
    readonly property bool highlightStyle: Plasmoid.configuration.activeTileStyle === 1

    readonly property int iconSize: root.tileIconSize

    // The same for every width, so tiles of different widths line up in a row
    implicitHeight: root.tileHeight

    Item {
        id: body
        anchors.fill: parent

        scale: Plasmoid.configuration.animateClick && main.pressed ? 0.95 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: main.pressed ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 2
            }
        }

        PC3.Button {
            id: main
            anchors.fill: parent
            // The tile itself is drawn by the Plasma style: normal, hover, focus, and
            // pressed while on
            checked: tile.checked
            enabled: tile.toggleEnabled
            text: tile.fullLabel
            // A custom tile's name may contain "&": no Alt shortcut from it
            Kirigami.MnemonicData.enabled: false
            padding: tile.compact ? Kirigami.Units.largeSpacing : Math.round(Kirigami.Units.largeSpacing * 1.5)
            // Small, so that the bigger icon, name and state fit one above the other
            verticalPadding: Math.round(Kirigami.Units.smallSpacing * 1.5)
            horizontalPadding: tile.compact ? Kirigami.Units.smallSpacing : Math.round(Kirigami.Units.largeSpacing * 1.25)

            // Colours inside the button follow its own (Button) colour set, as Plasma's do
            readonly property bool filled: tile.checked && tile.highlightStyle
            readonly property color fg: filled ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            readonly property color iconColor: filled ? Kirigami.Theme.highlightedTextColor
                : (tile.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor)

            Accessible.role: Accessible.Button
            Accessible.name: tile.fullLabel
            Accessible.description: tile.status
            Accessible.checkable: true
            Accessible.checked: tile.checked

            onClicked: tile.activated()

            PC3.ToolTip.text: tile.compact && tile.status !== "" ? tile.fullLabel + " · " + tile.status : tile.fullLabel
            PC3.ToolTip.visible: hovered && (tile.compact || tile.fullLabel !== tile.label)
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

            // Right click opens the details, like the chevron
            TapHandler {
                acceptedButtons: Qt.RightButton
                enabled: tile.hasDetails
                onTapped: tile.detailsRequested()
            }

            contentItem: Item {
                implicitWidth: Kirigami.Units.gridUnit * 4
                implicitHeight: Kirigami.Units.gridUnit * 3

                // "Highlight" style: the theme's highlight colour fills the tile while it's on
                Rectangle {
                    x: -main.leftPadding + main.leftInset
                    y: -main.topPadding + main.topInset
                    width: main.width - main.leftInset - main.rightInset
                    height: main.height - main.topInset - main.bottomInset
                    radius: Kirigami.Units.cornerRadius
                    color: Kirigami.Theme.highlightColor
                    opacity: main.filled ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                }

                // Half and third of a row: icon at the top, name and state at the bottom
                ColumnLayout {
                    anchors.fill: parent
                    visible: !tile.wide && !tile.compact
                    spacing: 0

                    Kirigami.Icon {
                        Layout.preferredWidth: tile.iconSize
                        Layout.preferredHeight: tile.iconSize
                        // Exactly this size, not the nearest standard one
                        roundToIconSize: false
                        source: tile.iconName
                        color: main.iconColor
                        isMask: true
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        text: tile.label
                        color: main.fg
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: tile.status
                        color: main.fg
                        opacity: 0.75
                        font: Kirigami.Theme.smallFont
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }

                // A whole row: icon, then name and state, side by side
                RowLayout {
                    anchors.fill: parent
                    anchors.rightMargin: tile.hasDetails ? more.width : 0
                    visible: tile.wide
                    spacing: Kirigami.Units.largeSpacing

                    Kirigami.Icon {
                        Layout.preferredWidth: tile.iconSize
                        Layout.preferredHeight: tile.iconSize
                        // Exactly this size, not the nearest standard one
                        roundToIconSize: false
                        source: tile.iconName
                        color: main.iconColor
                        isMask: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PC3.Label {
                            Layout.fillWidth: true
                            text: tile.fullLabel
                            color: main.fg
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        PC3.Label {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: tile.status
                            color: main.fg
                            opacity: 0.75
                            font: Kirigami.Theme.smallFont
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                }

                // A quarter of a row: icon and name, centred
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: tile.compact
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: tile.iconSize
                        Layout.preferredHeight: tile.iconSize
                        // Exactly this size, not the nearest standard one
                        roundToIconSize: false
                        source: tile.iconName
                        color: main.iconColor
                        isMask: true
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.label
                        color: main.fg
                        font: Kirigami.Theme.smallFont
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }
        }

        PC3.ToolButton {
            id: more
            visible: tile.hasDetails
            readonly property real side: Math.round(root.tileArrowSize * (tile.compact ? 1.3 : 1.6))
            width: side
            height: side
            // Wide: centred on the right; otherwise in line with the icon in the top corner
            anchors.right: parent.right
            anchors.rightMargin: tile.compact ? Kirigami.Units.smallSpacing / 2
                : Math.round(main.rightPadding - (width - root.tileArrowSize) / 2)
            anchors.verticalCenter: tile.wide ? parent.verticalCenter : undefined
            anchors.top: tile.wide ? undefined : parent.top
            anchors.topMargin: tile.compact ? Kirigami.Units.smallSpacing / 2
                : Math.round(main.topPadding + tile.iconSize / 2 - height / 2)
            // Same colour set as the tile under it
            Kirigami.Theme.colorSet: Kirigami.Theme.Button
            Kirigami.Theme.inherit: false

            icon.name: Qt.application.layoutDirection === Qt.RightToLeft ? "go-previous-symbolic" : "go-next-symbolic"
            icon.width: root.tileArrowSize
            icon.height: root.tileArrowSize
            icon.color: main.fg
            display: PC3.AbstractButton.IconOnly
            text: tile.detailsTooltip
            // Only shown on hover in the quarter tiles, where room is short
            opacity: !tile.compact || hovered || main.hovered || visualFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

            onClicked: tile.detailsRequested()

            PC3.ToolTip.text: tile.detailsTooltip
            PC3.ToolTip.visible: hovered
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
    }
}
