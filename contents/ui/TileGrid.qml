import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "TileSpec.js" as TileSpec

// The tiles, in the popup. Each is 1/1, 1/2, 1/3 or 1/4 of a row wide
// (its own width, or the default); they wrap to the next row when they don't fit. Every tile
// is its own Loader, so a missing Plasma component only hides that tile.
Flow {
    id: grid

    // Tile id (as stored in the "tiles" setting) → file in tiles/
    readonly property var tileFiles: ({
        "wifi": "WifiTile.qml",
        "bluetooth": "BluetoothTile.qml",
        "nightlight": "NightLightTile.qml",
        "dnd": "DndTile.qml",
        "airplane": "AirplaneTile.qml",
        "powerprofile": "PowerProfileTile.qml",
        "microphone": "MicrophoneTile.qml",
        "kdeconnect": "KdeConnectTile.qml",
        "keepawake": "KeepAwakeTile.qml",
        "darkmode": "DarkModeTile.qml",
        "clipboard": "ClipboardTile.qml",
        "colorpicker": "ColorPickerTile.qml",
        "screenshot": "ScreenshotTile.qml",
        "hotspot": "HotspotTile.qml",
        "vpn": "VpnTile.qml",
        "tailscale": "TailscaleTile.qml",
        "matugen": "MatugenTile.qml"
    })

    readonly property int defaultPerRow: Math.max(1, Math.min(4, Plasmoid.configuration.tilesPerRow))

    spacing: Math.round(Kirigami.Units.largeSpacing * 1.25)

    Repeater {
        model: Plasmoid.configuration.tiles

        delegate: Loader {
            id: tileLoader
            required property string modelData
            readonly property var spec: TileSpec.parse(modelData)
            readonly property bool custom: TileSpec.isCustom(spec.id)
            readonly property int perRow: spec.perRow > 0 ? spec.perRow : grid.defaultPerRow
            readonly property bool shown: status === Loader.Ready && item.available

            visible: shown
            // Rounded down so a row of quarters never wraps by a fraction of a pixel
            width: Math.floor((grid.width - grid.spacing * (perRow - 1)) / perRow)
            height: item ? item.implicitHeight : 0
            source: custom ? "tiles/CustomTile.qml"
                : (grid.tileFiles[spec.id] ? "tiles/" + grid.tileFiles[spec.id] : "")
            onLoaded: {
                item.perRow = Qt.binding(() => tileLoader.perRow);
                if (custom) {
                    item.uid = TileSpec.customUid(spec.id);
                }
            }
        }
    }
}
