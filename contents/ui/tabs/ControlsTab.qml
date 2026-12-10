import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import ".."

// Tiles, sliders and the now-playing card. Every tile and row is its own Loader, so a
// missing Plasma component only hides that part.
Item {
    id: controls

    // The tab area can be taller than this (when a page needs more room); the content stays
    // at the top. When it's shorter, the content scrolls.
    implicitHeight: content.implicitHeight

    PC3.ScrollView {
        id: scroll
        anchors.fill: parent
        contentWidth: availableWidth
        PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

        ColumnLayout {
            id: content
            width: scroll.availableWidth
            spacing: Math.round(Kirigami.Units.largeSpacing * 2.5)

            Loader {
                id: weatherBanner
                readonly property bool shown: status === Loader.Ready && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showWeather
                source: "../WeatherBanner.qml"
            }

            TileGrid {
                Layout.fillWidth: true
                // Closer to the banner than the sliders are to the tiles
                Layout.topMargin: weatherBanner.shown
                    ? Math.round(Kirigami.Units.largeSpacing * 1.25) - content.spacing : 0
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing
                visible: Plasmoid.configuration.showSliders && (volumeRow.shown || brightnessRows.shown)

                Loader {
                    id: volumeRow
                    readonly property bool shown: status === Loader.Ready && item.available
                    Layout.fillWidth: true
                    visible: shown
                    active: Plasmoid.configuration.showSliders
                    source: "../rows/VolumeRow.qml"
                }
                Loader {
                    id: brightnessRows
                    readonly property bool shown: status === Loader.Ready && item.available
                    Layout.fillWidth: true
                    visible: shown
                    active: Plasmoid.configuration.showSliders
                    source: "../rows/BrightnessRows.qml"
                }
            }

            Loader {
                readonly property bool shown: status === Loader.Ready && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showMedia
                source: "../rows/MediaCard.qml"
            }

            // Pop up like the media card while there is something to show
            Loader {
                readonly property bool shown: status === Loader.Ready && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showDevices
                source: "../rows/DevicesCard.qml"
            }

            Loader {
                readonly property bool shown: status === Loader.Ready && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showPrintQueue
                source: "../rows/PrintQueueCard.qml"
            }
        }
    }
}
