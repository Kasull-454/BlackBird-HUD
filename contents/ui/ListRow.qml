import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// A row in the drill-in pages (networks, Bluetooth devices, audio devices).
// Hover and the active row use the Plasma style's list highlight (widgets/viewitem).
T.AbstractButton {
    id: row

    property string iconName
    property string title
    property string subtitle
    property bool active: false
    property bool busy: false
    // Extra items on the right (lock icon, Disconnect button, ...)
    default property alias trailing: trailingRow.data

    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: Math.max(Kirigami.Units.gridUnit * 2.8, contentItem.implicitHeight + topPadding + bottomPadding)
    padding: Kirigami.Units.largeSpacing
    hoverEnabled: true

    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: subtitle

    background: PlasmaExtras.Highlight {
        hovered: row.hovered || row.visualFocus
        // "selected" for the active row (and while pressed), "hover" otherwise
        pressed: row.active || row.pressed
        visible: row.active || row.pressed || row.hovered || row.visualFocus
    }

    contentItem: RowLayout {
        spacing: Kirigami.Units.largeSpacing

        Item {
            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium

            Kirigami.Icon {
                anchors.fill: parent
                source: row.iconName
                visible: !row.busy
            }
            PC3.BusyIndicator {
                anchors.fill: parent
                running: row.busy
                visible: row.busy
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PC3.Label {
                Layout.fillWidth: true
                text: row.title
                font.weight: row.active ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PC3.Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.subtitle
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }

        RowLayout {
            id: trailingRow
            spacing: Kirigami.Units.smallSpacing
        }
    }
}
