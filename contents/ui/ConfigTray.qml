import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "TrayRules.js" as TrayRules

// Turning off the system tray entries that BlackBird HUD's controls replace (done by TraySync.qml)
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
    property alias cfg_syncTray: syncCheck.checked
    property var cfg_trayKeep: []
    property var cfg_syncTrayDefault
    property var cfg_trayKeepDefault

    // The other settings and the ones Plasma adds: kept as they are (only the page on
    // screen is saved)
    property bool cfg_expanding
    property int cfg_length
    property var cfg_tailscaleInterval
    property var cfg_tailscaleIntervalDefault
    property var cfg_tailscaleOffline
    property var cfg_tailscaleOfflineDefault
    property var cfg_tailscaleDemo
    property var cfg_tailscaleDemoDefault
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
    property var cfg_tiles
    property var cfg_tilesDefault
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
    property var cfg_showUser
    property var cfg_showUserDefault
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
    property var cfg_tilesPerRow
    property var cfg_tilesPerRowDefault
    property var cfg_activeTileStyle
    property var cfg_activeTileStyleDefault
    property var cfg_customTiles
    property var cfg_customTilesDefault
    property var cfg_customTilesOn
    property var cfg_customTilesOnDefault

    readonly property var names: ({
        "org.kde.plasma.networkmanagement": [i18n("Networks"), i18n("Wi-Fi tile")],
        "org.kde.plasma.bluetooth": [i18n("Bluetooth"), i18n("Bluetooth tile")],
        "org.kde.plasma.volume": [i18n("Audio Volume"), i18n("Volume slider or mixer")],
        "org.kde.plasma.brightness": [i18n("Brightness and Color"), i18n("Brightness sliders")],
        "org.kde.plasma.mediacontroller": [i18n("Media Player"), i18n("Media player")],
        "org.scelles.tailscale": [i18n("Tailscale (widget by Sébastien Celles)"), i18n("Tailscale tile")],
        "org.kde.kdeconnect": [i18n("KDE Connect"), i18n("KDE Connect tile")],
        "org.kde.plasma.devicenotifier": [i18n("Disks & Devices"), i18n("Removable devices")],
        "org.kde.plasma.printmanager": [i18n("Printers"), i18n("Print queue")]
    })

    function setKept(plugin, kept) {
        const list = Array.from(cfg_trayKeep).filter(p => p !== plugin);
        cfg_trayKeep = kept ? list.concat([plugin]) : list;
    }

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: syncCheck
            Kirigami.FormData.label: i18n("System tray:")
            text: i18n("Turn off the entries that BlackBird HUD's controls replace")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("When a control is on in BlackBird HUD, its system tray entry is turned off. Turn off the control, or this option, and the entry comes back. Entries you turned off yourself stay off. Before removing this widget, turn this option off so the entries come back.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Entries BlackBird HUD may turn off:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            enabled: syncCheck.checked
            spacing: 0

            Repeater {
                model: TrayRules.rules
                delegate: QQC2.CheckBox {
                    required property var modelData
                    text: i18nc("System tray entry ← the BlackBird HUD control that replaces it", "%1 ← %2",
                        page.names[modelData.plugin][0], page.names[modelData.plugin][1])
                    checked: !Array.from(page.cfg_trayKeep).includes(modelData.plugin)
                    onToggled: page.setKept(modelData.plugin, !checked)
                }
            }
        }

        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("Notifications and Clipboard always stay on: the first shows the notification popups, the second keeps the clipboard history that BlackBird HUD uses too.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
        }
    }
}
