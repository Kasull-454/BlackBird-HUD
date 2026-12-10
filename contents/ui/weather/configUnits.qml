import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid

import "code/i18n.js" as I18n

KCM.SimpleKCM {
    id: unitsPage

    // Every setting of the widget, as Plasma passes them all to each page


    property bool cfg_expanding
    property int cfg_length
    // Every setting of the widget, as Plasma passes them all to each page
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
    property var cfg_showWeather
    property var cfg_showWeatherDefault
    property var cfg_weatherUseSystemLocation
    property var cfg_weatherUseSystemLocationDefault
    property var cfg_weatherLocationsJson
    property var cfg_weatherLocationsJsonDefault
    property var cfg_weatherActiveLocationIndex
    property var cfg_weatherActiveLocationIndexDefault
    property var cfg_weatherTemperatureUnitDefault
    property var cfg_weatherWindSpeedUnitDefault
    property var cfg_weatherPressureUnitDefault
    property var cfg_weatherTimeFormatDefault
    property var cfg_weatherRefreshIntervalMinutesDefault


    property string cfg_weatherTemperatureUnit: "celsius"
    property string cfg_weatherWindSpeedUnit: "kmh"
    property string cfg_weatherPressureUnit: "hpa"
    property string cfg_weatherTimeFormat: "auto"
    property int cfg_weatherRefreshIntervalMinutes: 15

    readonly property string langSetting: "auto"

    function tr(key, params) {
        return I18n.t(key, unitsPage.langSetting, params);
    }

    function indexForValue(modelList, val) {
        for (var i = 0; i < modelList.length; i++) {
            if (modelList[i].value === val) return i;
        }
        return 0;
    }

    readonly property var tempOptions: [
        { value: "celsius", text: tr("celsius") },
        { value: "fahrenheit", text: tr("fahrenheit") }
    ]

    readonly property var windOptions: [
        { value: "kmh", text: tr("kmh") },
        { value: "ms", text: tr("ms") },
        { value: "mph", text: tr("mph") },
        { value: "kn", text: tr("kn") }
    ]

    readonly property var pressureOptions: [
        { value: "hpa", text: tr("hpa") },
        { value: "inhg", text: tr("inhg") },
        { value: "mmhg", text: tr("mmhg") }
    ]

    readonly property var timeOptions: [
        { value: "auto", text: tr("timeAuto") },
        { value: "24h", text: tr("time24h") },
        { value: "12h", text: tr("time12h") }
    ]

    readonly property var refreshOptions: [
        { value: 5, text: tr("everyMinutes", { n: 5 }) },
        { value: 10, text: tr("everyMinutes", { n: 10 }) },
        { value: 15, text: tr("everyMinutes", { n: 15 }) },
        { value: 30, text: tr("everyMinutes", { n: 30 }) },
        { value: 60, text: tr("everyHour") }
    ]

    Kirigami.FormLayout {
        QQC2.ComboBox {
            Kirigami.FormData.label: unitsPage.tr("temperatureUnit") + ":"
            model: unitsPage.tempOptions
            textRole: "text"
            currentIndex: unitsPage.indexForValue(unitsPage.tempOptions, unitsPage.cfg_weatherTemperatureUnit)
            onActivated: unitsPage.cfg_weatherTemperatureUnit = unitsPage.tempOptions[currentIndex].value
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: unitsPage.tr("windSpeedUnit") + ":"
            model: unitsPage.windOptions
            textRole: "text"
            currentIndex: unitsPage.indexForValue(unitsPage.windOptions, unitsPage.cfg_weatherWindSpeedUnit)
            onActivated: unitsPage.cfg_weatherWindSpeedUnit = unitsPage.windOptions[currentIndex].value
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: unitsPage.tr("pressureUnit") + ":"
            model: unitsPage.pressureOptions
            textRole: "text"
            currentIndex: unitsPage.indexForValue(unitsPage.pressureOptions, unitsPage.cfg_weatherPressureUnit)
            onActivated: unitsPage.cfg_weatherPressureUnit = unitsPage.pressureOptions[currentIndex].value
        }


        QQC2.ComboBox {
            Kirigami.FormData.label: unitsPage.tr("timeFormat") + ":"
            model: unitsPage.timeOptions
            textRole: "text"
            currentIndex: unitsPage.indexForValue(unitsPage.timeOptions, unitsPage.cfg_weatherTimeFormat)
            onActivated: unitsPage.cfg_weatherTimeFormat = unitsPage.timeOptions[currentIndex].value
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: unitsPage.tr("refreshInterval") + ":"
            model: unitsPage.refreshOptions
            textRole: "text"
            currentIndex: unitsPage.indexForValue(unitsPage.refreshOptions, unitsPage.cfg_weatherRefreshIntervalMinutes)
            onActivated: unitsPage.cfg_weatherRefreshIntervalMinutes = unitsPage.refreshOptions[currentIndex].value
        }
    }
}
