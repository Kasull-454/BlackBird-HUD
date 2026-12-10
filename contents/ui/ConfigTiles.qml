import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes
import "TileSpec.js" as TileSpec

// Which tiles appear, in which order and how wide, plus any number of custom tiles that run
// your own commands. The idea of custom ON/OFF buttons comes from Kontrol Center by
// ItsNotMeBro87 (https://github.com/ItsNotMeBro87/plasma6-kontrol-center).
KCM.SimpleKCM {
    id: page

    // Every setting of the widget, as Plasma passes them all to each page


    // Every setting of the widget, as Plasma passes them all to each page
    property var cfg_showWeather
    property var cfg_showWeatherDefault
    property var cfg_weatherUseSystemLocation
    property var cfg_weatherUseSystemLocationDefault
    property var cfg_weatherLocationsJson
    property var cfg_weatherLocationsJsonDefault
    property var cfg_weatherActiveLocationIndex
    property var cfg_weatherActiveLocationIndexDefault
    property var cfg_weatherTemperatureUnit
    property var cfg_weatherTemperatureUnitDefault
    property var cfg_weatherWindSpeedUnit
    property var cfg_weatherWindSpeedUnitDefault
    property var cfg_weatherPressureUnit
    property var cfg_weatherPressureUnitDefault
    property var cfg_weatherTimeFormat
    property var cfg_weatherTimeFormatDefault
    property var cfg_weatherRefreshIntervalMinutes
    property var cfg_weatherRefreshIntervalMinutesDefault


    // The other settings (only the page on screen is saved)

    // Edited here
    property var cfg_tiles: []
    property int cfg_tilesPerRow: 3
    property int cfg_activeTileStyle: 0
    property string cfg_customTiles: "[]"
    property var cfg_customTilesOn: []
    property alias cfg_tailscaleInterval: tailscaleSpin.value
    property alias cfg_tailscaleOffline: tailscaleOfflineCheck.checked
    property alias cfg_tailscaleDemo: tailscaleDemoCheck.checked

    property var cfg_tilesDefault
    property int cfg_tilesPerRowDefault
    property int cfg_activeTileStyleDefault
    property string cfg_customTilesDefault
    property var cfg_customTilesOnDefault
    property var cfg_tailscaleIntervalDefault
    property var cfg_tailscaleOfflineDefault
    property var cfg_tailscaleDemoDefault

    // The other settings and the ones Plasma adds: kept as they are (only the page on
    // screen is saved)
    property bool cfg_expanding
    property int cfg_length
    property var cfg_icon
    property var cfg_iconDefault
    property var cfg_showNetworkIndicator
    property var cfg_showNetworkIndicatorDefault
    property var cfg_showVolumeIndicator
    property var cfg_showVolumeIndicatorDefault
    property var cfg_showBatteryIndicator
    property var cfg_showBatteryIndicatorDefault
    property var cfg_showNotificationIndicator
    property var cfg_showNotificationIndicatorDefault
    property var cfg_showMediaIndicator
    property var cfg_showMediaIndicatorDefault
    property var cfg_showUser
    property var cfg_showUserDefault
    property var cfg_showSliders
    property var cfg_showSlidersDefault
    property var cfg_showMedia
    property var cfg_showMediaDefault
    property var cfg_showDevices
    property var cfg_showDevicesDefault
    property var cfg_showPrintQueue
    property var cfg_showPrintQueueDefault
    property var cfg_showNotificationsTab
    property var cfg_showNotificationsTabDefault
    property var cfg_headerIconSize
    property var cfg_headerIconSizeDefault
    property var cfg_headerHeight
    property var cfg_headerHeightDefault
    property var cfg_headerBadge
    property var cfg_headerBadgeDefault
    property var cfg_colorHistory
    property var cfg_colorHistoryDefault
    property var cfg_lightColorScheme
    property var cfg_lightColorSchemeDefault
    property var cfg_darkColorScheme
    property var cfg_darkColorSchemeDefault
    property var cfg_lightPlasmaStyle
    property var cfg_lightPlasmaStyleDefault
    property var cfg_darkPlasmaStyle
    property var cfg_darkPlasmaStyleDefault
    property var cfg_lightIconTheme
    property var cfg_lightIconThemeDefault
    property var cfg_darkIconTheme
    property var cfg_darkIconThemeDefault
    property var cfg_animateClick
    property var cfg_animateClickDefault
    property var cfg_syncTray
    property var cfg_syncTrayDefault
    property var cfg_trayKeep
    property var cfg_trayKeepDefault

    // ---- Custom tiles ----
    readonly property var customList: {
        try {
            const list = JSON.parse(cfg_customTiles || "[]");
            return Array.isArray(list) ? list : [];
        } catch (e) {
            return [];
        }
    }

    // The custom tile open in the editor below the list
    property string editingUid: ""
    readonly property var editing: customList.find(t => t.uid === editingUid) ?? null

    function saveCustom(list) {
        cfg_customTiles = JSON.stringify(list);
    }

    function addCustom() {
        const uid = TileSpec.newUid();
        const list = customList.slice();
        list.push({ uid: uid, name: "", icon: "system-run-symbolic", onCommand: "", offCommand: "", statusCommand: "" });
        saveCustom(list);
        // Shown in the popup straight away, at the end
        cfg_tiles = Array.from(cfg_tiles).concat(["custom-" + uid]);
        editingUid = uid;
    }

    function setCustomField(uid, field, value) {
        saveCustom(customList.map(t => {
            if (t.uid !== uid) {
                return t;
            }
            const copy = Object.assign({}, t);
            copy[field] = value;
            return copy;
        }));
    }

    function removeCustom(uid) {
        saveCustom(customList.filter(t => t.uid !== uid));
        cfg_tiles = Array.from(cfg_tiles).filter(e => TileSpec.parse(e).id !== "custom-" + uid);
        cfg_customTilesOn = Array.from(cfg_customTilesOn).filter(u => u !== uid);
        if (editingUid === uid) {
            editingUid = "";
        }
    }

    // ---- The tile list ----
    readonly property var builtinTiles: [
        { id: "wifi", name: i18n("Wi-Fi"), icon: "network-wireless-symbolic" },
        { id: "bluetooth", name: i18n("Bluetooth"), icon: "network-bluetooth" },
        { id: "nightlight", name: i18n("Night Light"), icon: "redshift-status-on" },
        { id: "dnd", name: i18n("Do Not Disturb"), icon: "notifications-disabled-symbolic" },
        { id: "airplane", name: i18n("Airplane Mode"), icon: "network-flightmode-on" },
        { id: "powerprofile", name: i18n("Power Mode"), icon: "speedometer" },
        { id: "microphone", name: i18n("Microphone"), icon: "microphone-sensitivity-high" },
        { id: "kdeconnect", name: i18n("KDE Connect"), icon: "kdeconnect-tray-symbolic" },
        { id: "keepawake", name: i18n("Caffeine"), icon: "system-suspend-inhibited" },
        { id: "darkmode", name: i18n("Dark Mode"), icon: "weather-clear-night-symbolic" },
        { id: "clipboard", name: i18n("Clipboard"), icon: "klipper-symbolic" },
        { id: "colorpicker", name: i18n("Color Picker"), icon: "color-picker-symbolic" },
        { id: "screenshot", name: i18n("Screenshot"), icon: "camera-photo-symbolic" },
        { id: "hotspot", name: i18n("Hotspot"), icon: "network-wireless-hotspot-symbolic" },
        { id: "vpn", name: i18n("VPN"), icon: "network-vpn-symbolic" },
        { id: "tailscale", name: "Tailscale", icon: "network-workgroup-symbolic" },
        { id: "matugen", name: i18n("Matugen"), icon: "color-management-symbolic" }
    ]
    readonly property var allTiles: builtinTiles.concat(customList.map(t => ({
        id: "custom-" + t.uid,
        uid: t.uid,
        custom: true,
        name: t.name || i18n("Custom tile"),
        icon: t.icon || "system-run-symbolic"
    })))

    // The shown tiles, in their order, as { id, perRow }
    readonly property var shownSpecs: Array.from(cfg_tiles).map(e => TileSpec.parse(e)).filter(s => allTiles.some(t => t.id === s.id))
    readonly property var shownIds: shownSpecs.map(s => s.id)
    // Shown tiles first, in their order, then the hidden ones
    readonly property var order: shownIds.concat(allTiles.map(t => t.id).filter(id => !shownIds.includes(id)))

    function tileInfo(id) {
        return allTiles.find(t => t.id === id);
    }

    function perRowOf(id) {
        const spec = shownSpecs.find(s => s.id === id);
        return spec ? spec.perRow : 0;
    }

    function writeSpecs(specs) {
        cfg_tiles = specs.map(s => TileSpec.format(s.id, s.perRow));
    }

    function setShown(id, shown) {
        const specs = shownSpecs.filter(s => s.id !== id);
        if (shown) {
            specs.push({ id: id, perRow: 0 });
        }
        writeSpecs(specs);
    }

    function setPerRow(id, perRow) {
        writeSpecs(shownSpecs.map(s => s.id === id ? { id: id, perRow: perRow } : s));
    }

    function move(id, delta) {
        const specs = shownSpecs.slice();
        const i = specs.findIndex(s => s.id === id);
        const j = i + delta;
        if (i < 0 || j < 0 || j >= specs.length) {
            return;
        }
        const t = specs[i];
        specs[i] = specs[j];
        specs[j] = t;
        writeSpecs(specs);
    }

    // Width choices: tiles per row. 0 = the default width set above the list.
    readonly property var widthChoices: [
        { perRow: 0, label: i18nc("Tile width", "Default") },
        { perRow: 4, label: i18nc("Tile width: a quarter of a row", "¼ row") },
        { perRow: 3, label: i18nc("Tile width: a third of a row", "⅓ row") },
        { perRow: 2, label: i18nc("Tile width: half a row", "½ row") },
        { perRow: 1, label: i18nc("Tile width: the whole row", "Full row") }
    ]
    readonly property var defaultChoices: [
        { perRow: 4, label: i18n("4 per row (icon and name)") },
        { perRow: 3, label: i18n("3 per row") },
        { perRow: 2, label: i18n("2 per row") },
        { perRow: 1, label: i18n("1 per row (wide)") }
    ]

    component CommandField: QQC2.TextField {
        Layout.fillWidth: true
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        font.family: "monospace"
    }

    component SmallToolButton: QQC2.ToolButton {
        display: QQC2.AbstractButton.IconOnly
        QQC2.ToolTip.text: text
        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Default tile width:")
            model: page.defaultChoices
            textRole: "label"
            currentIndex: Math.max(0, page.defaultChoices.findIndex(c => c.perRow === page.cfg_tilesPerRow))
            onActivated: index => page.cfg_tilesPerRow = page.defaultChoices[index].perRow
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Tiles that are on:")
            model: [i18n("Pressed, like any Plasma button"), i18n("Filled with the highlight colour")]
            currentIndex: page.cfg_activeTileStyle === 1 ? 1 : 0
            onActivated: index => page.cfg_activeTileStyle = index
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Tiles:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0

            Repeater {
                model: page.order

                delegate: RowLayout {
                    id: tileRow

                    required property string modelData
                    readonly property var info: page.tileInfo(modelData)
                    readonly property bool shown: page.shownIds.includes(modelData)
                    readonly property int position: page.shownIds.indexOf(modelData)
                    readonly property int perRow: page.perRowOf(modelData)

                    spacing: Kirigami.Units.smallSpacing

                    QQC2.CheckBox {
                        checked: tileRow.shown
                        onToggled: page.setShown(tileRow.modelData, checked)
                        Accessible.name: tileRow.info.name
                    }
                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        source: tileRow.info.icon
                        opacity: tileRow.shown ? 1 : 0.5
                    }
                    QQC2.Label {
                        Layout.minimumWidth: Kirigami.Units.gridUnit * 8
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 10
                        text: tileRow.info.name
                        elide: Text.ElideRight
                        opacity: tileRow.shown ? 1 : 0.6
                    }
                    QQC2.ComboBox {
                        enabled: tileRow.shown
                        model: page.widthChoices
                        textRole: "label"
                        currentIndex: Math.max(0, page.widthChoices.findIndex(c => c.perRow === tileRow.perRow))
                        onActivated: index => page.setPerRow(tileRow.modelData, page.widthChoices[index].perRow)
                        Accessible.name: i18n("Width of %1", tileRow.info.name)
                    }
                    SmallToolButton {
                        icon.name: "arrow-up"
                        text: i18n("Move up")
                        enabled: tileRow.shown && tileRow.position > 0
                        onClicked: page.move(tileRow.modelData, -1)
                    }
                    SmallToolButton {
                        icon.name: "arrow-down"
                        text: i18n("Move down")
                        enabled: tileRow.shown && tileRow.position < page.shownIds.length - 1
                        onClicked: page.move(tileRow.modelData, 1)
                    }
                    SmallToolButton {
                        visible: tileRow.info.custom === true
                        icon.name: "document-edit"
                        text: i18n("Edit this custom tile")
                        checkable: true
                        checked: page.editingUid === tileRow.info.uid
                        onClicked: page.editingUid = checked ? tileRow.info.uid : ""
                    }
                    SmallToolButton {
                        visible: tileRow.info.custom === true
                        icon.name: "edit-delete"
                        text: i18n("Delete this custom tile")
                        onClicked: page.removeCustom(tileRow.info.uid)
                    }
                }
            }

            QQC2.Button {
                Layout.topMargin: Kirigami.Units.smallSpacing
                icon.name: "list-add"
                text: i18n("Add Custom Tile")
                onClicked: page.addCustom()
            }

            QQC2.Label {
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                text: i18n("Tiles wrap to the next row when they don't fit. Tiles for hardware this computer doesn't have (for example Wi-Fi on a desktop) hide themselves.")
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                wrapMode: Text.WordWrap
            }
        }

        // ---- Tailscale ----
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Tailscale"
            visible: page.shownIds.includes("tailscale")
        }
        QQC2.SpinBox {
            id: tailscaleSpin
            Kirigami.FormData.label: i18n("Check every (seconds):")
            // Some widget styles make it too narrow for its number
            Layout.minimumWidth: Kirigami.Units.gridUnit * 6
            visible: page.shownIds.includes("tailscale")
            from: 1
            to: 300
        }
        QQC2.CheckBox {
            id: tailscaleOfflineCheck
            visible: page.shownIds.includes("tailscale")
            text: i18n("List the devices that are offline too")
        }
        QQC2.CheckBox {
            id: tailscaleDemoCheck
            visible: page.shownIds.includes("tailscale")
            text: i18n("Demo: made-up devices, without using Tailscale")
        }

        // ---- Editor for the chosen custom tile ----
        Kirigami.Separator {
            visible: page.editing !== null
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: page.editing ? (page.editing.name || i18n("Custom tile")) : ""
        }

        RowLayout {
            visible: page.editing !== null
            Kirigami.FormData.label: i18n("Name and icon:")

            QQC2.Button {
                icon.name: page.editing?.icon || "system-run-symbolic"
                icon.width: Kirigami.Units.iconSizes.medium
                icon.height: Kirigami.Units.iconSizes.medium
                display: QQC2.AbstractButton.IconOnly
                text: i18n("Choose an icon")
                onClicked: iconDialog.open()
                QQC2.ToolTip.text: text
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

                KIconThemes.IconDialog {
                    id: iconDialog
                    onIconNameChanged: {
                        if (iconName && page.editing) {
                            page.setCustomField(page.editingUid, "icon", iconName);
                        }
                    }
                }
            }
            QQC2.TextField {
                Layout.fillWidth: true
                placeholderText: i18n("Custom tile")
                maximumLength: 32
                text: page.editing?.name ?? ""
                onTextEdited: page.setCustomField(page.editingUid, "name", text)
            }
        }
        CommandField {
            visible: page.editing !== null
            Kirigami.FormData.label: i18n("ON command:")
            placeholderText: i18nc("Example command", "e.g. systemctl --user start syncthing")
            text: page.editing?.onCommand ?? ""
            onTextEdited: page.setCustomField(page.editingUid, "onCommand", text)
        }
        CommandField {
            visible: page.editing !== null
            Kirigami.FormData.label: i18n("OFF command:")
            placeholderText: i18nc("Example command", "e.g. systemctl --user stop syncthing")
            text: page.editing?.offCommand ?? ""
            onTextEdited: page.setCustomField(page.editingUid, "offCommand", text)
        }
        CommandField {
            visible: page.editing !== null
            Kirigami.FormData.label: i18n("Status command:")
            placeholderText: i18nc("Example command", "Optional, e.g. systemctl --user is-active syncthing")
            text: page.editing?.statusCommand ?? ""
            onTextEdited: page.setCustomField(page.editingUid, "statusCommand", text)
        }

        QQC2.Label {
            visible: page.editing !== null
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            text: i18n("ON and OFF commands make the tile a toggle; only an ON command makes it a button. Commands run with sh, so pipes and && work. A status command tells the tile whether it is on: exit code 0 means on. Without one, the tile remembers the state you last set. Commands that keep running (a server, a program) should be started with something that returns, like systemctl --user start or setsid -f.")
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
        }

        Kirigami.InlineMessage {
            visible: page.customList.length > 0
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            Layout.fillWidth: true
            type: Kirigami.MessageType.Warning
            text: i18n("Custom tiles' commands run as you, with your permissions. Only use commands you understand and trust.")
        }
    }
}
