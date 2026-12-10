import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "preferences-desktop-plasma"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Tiles")
        icon: "view-grid-symbolic"
        source: "ConfigTiles.qml"
    }
    ConfigCategory {
        name: i18n("System Tray")
        icon: "preferences-desktop-notification"
        source: "ConfigTray.qml"
    }
    ConfigCategory {
        name: i18nc("Settings page", "Weather: Locations")
        icon: "mark-location"
        source: "weather/configLocations.qml"
    }
    ConfigCategory {
        name: i18nc("Settings page", "Weather: Units")
        icon: "measure"
        source: "weather/configUnits.qml"
    }
}
