import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes

KCM.SimpleKCM {
    id: page

    // Every setting of the widget, as Plasma passes them all to each page


    // Every setting of the widget, as Plasma passes them all to each page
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

    // Injected by Plasma 6.7 into every applet config page
    property bool cfg_expanding
    property int cfg_length
    property string cfg_icon
    property alias cfg_showNetworkIndicator: networkCheck.checked
    property alias cfg_showVolumeIndicator: volumeCheck.checked
    property alias cfg_showBatteryIndicator: batteryCheck.checked
    property alias cfg_showNotificationIndicator: notificationCheck.checked
    property alias cfg_showMediaIndicator: mediaIndicatorCheck.checked
    property alias cfg_showUser: userCheck.checked
    property var cfg_tiles
    property alias cfg_showWeather: weatherCheck.checked
    property bool cfg_showWeatherDefault
    property alias cfg_showSliders: slidersCheck.checked
    property alias cfg_showMedia: mediaCheck.checked
    property alias cfg_showDevices: devicesCheck.checked
    property alias cfg_showPrintQueue: printQueueCheck.checked
    // Kept by the popup, not edited here
    property var cfg_colorHistory
    property string cfg_lightColorScheme
    property string cfg_darkColorScheme
    property string cfg_lightPlasmaStyle
    property string cfg_darkPlasmaStyle
    property string cfg_lightIconTheme
    property string cfg_darkIconTheme
    property alias cfg_showNotificationsTab: notificationsTabCheck.checked
    // 1 = Default, 2 = Large; 0 was Small and now counts as Default
    property int cfg_headerIconSize
    property alias cfg_headerHeight: headerHeightCombo.currentIndex
    property int cfg_headerBadge
    property alias cfg_animateClick: clickCheck.checked

    // Defaults Plasma passes in alongside the values
    property string cfg_iconDefault
    property var cfg_showNetworkIndicatorDefault
    property var cfg_showVolumeIndicatorDefault
    property var cfg_showBatteryIndicatorDefault
    property var cfg_showNotificationIndicatorDefault
    property var cfg_showMediaIndicatorDefault
    property bool cfg_showUserDefault
    property var cfg_tilesDefault
    property bool cfg_showSlidersDefault
    property bool cfg_showMediaDefault
    property bool cfg_showDevicesDefault
    property bool cfg_showPrintQueueDefault
    property var cfg_colorHistoryDefault
    property string cfg_lightColorSchemeDefault
    property string cfg_darkColorSchemeDefault
    property string cfg_lightPlasmaStyleDefault
    property string cfg_darkPlasmaStyleDefault
    property string cfg_lightIconThemeDefault
    property string cfg_darkIconThemeDefault
    property bool cfg_showNotificationsTabDefault
    property int cfg_headerIconSizeDefault
    property int cfg_headerHeightDefault
    property int cfg_headerBadgeDefault
    property bool cfg_animateClickDefault

    // Edited on the other pages (only the page on screen is saved)
    property var cfg_tailscaleInterval
    property var cfg_tailscaleIntervalDefault
    property var cfg_tailscaleOffline
    property var cfg_tailscaleOfflineDefault
    property var cfg_tailscaleDemo
    property var cfg_tailscaleDemoDefault
    property var cfg_syncTray
    property var cfg_syncTrayDefault
    property var cfg_trayKeep
    property var cfg_trayKeepDefault
    property var cfg_tilesPerRow
    property var cfg_tilesPerRowDefault
    property var cfg_activeTileStyle
    property var cfg_activeTileStyleDefault
    property var cfg_customTiles
    property var cfg_customTilesDefault
    property var cfg_customTilesOn
    property var cfg_customTilesOnDefault

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Panel icon:")
            icon.name: cfg_icon
            icon.width: Kirigami.Units.iconSizes.large
            icon.height: Kirigami.Units.iconSizes.large
            onClicked: iconDialog.open()

            QQC2.ToolTip.text: i18n("Shown when all panel indicators are hidden or unavailable")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: cfg_icon = iconName || "emblem-system-symbolic"
            }
        }

        QQC2.CheckBox {
            id: networkCheck
            Kirigami.FormData.label: i18n("Panel indicators:")
            text: i18n("Network")
        }
        QQC2.CheckBox {
            id: volumeCheck
            text: i18n("Volume (scroll to change it)")
        }
        QQC2.CheckBox {
            id: batteryCheck
            text: i18n("Battery")
        }
        QQC2.CheckBox {
            id: mediaIndicatorCheck
            text: i18n("Media, while playing or paused")
        }
        QQC2.CheckBox {
            id: notificationCheck
            text: i18n("Notifications, while unread or Do Not Disturb is on")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: weatherCheck
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Weather, above the tiles")
        }
        QQC2.CheckBox {
            id: slidersCheck
            text: i18n("Volume and brightness sliders")
        }
        QQC2.CheckBox {
            id: mediaCheck
            text: i18n("Media player")
        }
        QQC2.CheckBox {
            id: devicesCheck
            text: i18n("Removable devices, while plugged in")
        }
        QQC2.CheckBox {
            id: printQueueCheck
            text: i18n("Print queue, while printing")
        }

        QQC2.CheckBox {
            id: notificationsTabCheck
            Kirigami.FormData.label: i18n("Tabs:")
            text: i18n("Notifications")
        }

        QQC2.ComboBox {
            id: headerBadgeCombo
            Kirigami.FormData.label: i18n("Header shows:")
            // Shown in this order; the setting keeps its old numbers (3 = nothing), the
            // text-only one is 4
            readonly property var values: [0, 1, 2, 4, 3]
            model: [i18n("Battery (on laptops)"), i18n("CPU and RAM usage"), i18n("GPU and VRAM usage"), i18n("CPU, RAM, GPU and VRAM, as text"), i18n("Nothing")]
            currentIndex: Math.max(0, values.indexOf(page.cfg_headerBadge))
            onActivated: index => page.cfg_headerBadge = values[index]
        }
        QQC2.CheckBox {
            id: userCheck
            text: i18n("Profile picture and name, next to the buttons")
        }
        QQC2.ComboBox {
            id: headerHeightCombo
            Kirigami.FormData.label: i18n("Header height:")
            model: [i18nc("Header height", "Default"), i18nc("Header height", "Thin")]
        }
        QQC2.ComboBox {
            id: iconSizeCombo
            Kirigami.FormData.label: i18n("Header buttons:")
            model: [i18nc("Header button size", "Default"), i18nc("Header button size", "Large")]
            currentIndex: page.cfg_headerIconSize >= 2 ? 1 : 0
            onActivated: index => page.cfg_headerIconSize = index + 1
        }

        QQC2.CheckBox {
            id: clickCheck
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Squeeze tiles when clicked")
        }
    }
}
