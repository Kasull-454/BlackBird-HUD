import QtQuick
import QtPositioning
import org.kde.plasma.plasmoid

import "code/i18n.js" as I18n
import "code/weatherIcons.js" as WeatherIcons
import "code/units.js" as Units
import "code/weatherApi.js" as WeatherApi

// Modern Weather's logic (its main.qml, see LICENSE.weather), for the weather banner and page:
// the location (the system's, by GeoClue2 or by IP, or one saved in the settings) and the
// Open-Meteo forecast, refreshed every few minutes.
Item {
    id: weather

    readonly property string langSetting: "auto"
    readonly property string resolvedLang: I18n.resolveLang(langSetting)
    readonly property string tempUnit: Plasmoid.configuration.weatherTemperatureUnit || "celsius"
    readonly property string windUnit: Plasmoid.configuration.weatherWindSpeedUnit || "kmh"
    readonly property string pressureUnit: Plasmoid.configuration.weatherPressureUnit || "hpa"
    readonly property string timeFormat: Plasmoid.configuration.weatherTimeFormat || "auto"
    readonly property int refreshMinutes: Math.max(5, Plasmoid.configuration.weatherRefreshIntervalMinutes || 15)
    readonly property bool useSystemLocation: Plasmoid.configuration.weatherUseSystemLocation

    property var savedLocations: []
    // { name, admin1, country, latitude, longitude, source: "gps"|"ip"|"manual" }
    property var activeLocation: null
    property var systemLocationCache: null

    property var weatherData: null
    property bool isLoading: false
    property bool isLocating: false
    property string errorMessage: ""
    property var lastUpdated: null
    // Bumped by every new lookup: an answer to an older one (say, the system location asked for
    // just before switching to a saved place) arrives late and is dropped
    property int lookup: 0

    readonly property bool hasWeather: weatherData !== null && weatherData.current !== undefined
    readonly property var current: hasWeather ? weatherData.current : null
    readonly property var hourly: hasWeather ? weatherData.hourly : []
    readonly property var daily: hasWeather ? weatherData.daily : []
    readonly property url currentWeatherIcon: hasWeather
        ? WeatherIcons.iconUrl(current.weatherCode, current.isDay)
        : WeatherIcons.metricIconUrl("not-available")
    readonly property string currentTempFormatted: hasWeather ? Units.formatTemp(current.temperature, tempUnit, true) : "--"
    readonly property string currentConditionText: hasWeather
        ? I18n.weatherDescription(current.weatherCode, langSetting)
        : (isLoading || isLocating ? tr("loading") : tr("noLocation"))
    readonly property string locationName: activeLocation && activeLocation.name ? activeLocation.name
        : (useSystemLocation ? tr("systemLocation") : tr("noLocation"))
    // What the banner and page say when there is no forecast to show
    readonly property string stateText: {
        if (isLocating) return tr("locating");
        if (isLoading) return tr("loading");
        if (errorMessage.length > 0) return errorMessage;
        return tr("noLocationHint");
    }

    function tr(key, params) {
        return I18n.t(key, weather.langSetting, params);
    }

    // The helpers, for the page
    function iconUrl(code, isDay) { return WeatherIcons.iconUrl(code, isDay); }
    function metricIconUrl(name) { return WeatherIcons.metricIconUrl(name); }
    function gradient(code, isDay) { return WeatherIcons.accentGradient(code, isDay); }
    function temp(celsius, withUnit) { return Units.formatTemp(celsius, tempUnit, withUnit); }
    function wind(kmh) { return Units.formatWind(kmh, windUnit); }
    function windDirection(degrees) { return I18n.windDirection(degrees, langSetting); }
    function pressure(hpa) { return Units.formatPressure(hpa, pressureUnit); }
    function visibility(meters) { return Units.formatVisibility(meters, tempUnit, windUnit); }
    function isoTime(iso) { return Units.formatIsoTime(iso, timeFormat); }
    function clock(date) { return Units.formatDateClock(date, timeFormat); }
    function uvLevel(uv) { return I18n.uvLevel(uv, langSetting); }
    function weekday(isoDate) { return I18n.weekdayShort(isoDate, langSetting); }

    PositionSource {
        id: positionSource
        active: false
        updateInterval: 600000

        onPositionChanged: {
            const coord = position.coordinate;
            if (weather.useSystemLocation && weather.isLocating
                    && coord && coord.isValid && !isNaN(coord.latitude) && !isNaN(coord.longitude)) {
                gpsFallbackTimer.stop();
                positionSource.active = false;
                weather.handleSystemCoordinates(coord.latitude, coord.longitude);
            }
        }

        onSourceErrorChanged: {
            if (sourceError !== PositionSource.NoError && weather.useSystemLocation && weather.isLocating) {
                gpsFallbackTimer.stop();
                positionSource.active = false;
                weather.fallbackToIpLocation();
            }
        }
    }

    Timer {
        id: gpsFallbackTimer
        interval: 6000
        onTriggered: {
            positionSource.active = false;
            if (weather.useSystemLocation && weather.isLocating) {
                weather.fallbackToIpLocation();
            }
        }
    }

    Timer {
        interval: weather.refreshMinutes * 60 * 1000
        running: true
        repeat: true
        onTriggered: weather.refreshWeather(false)
    }

    function parseSavedLocations() {
        try {
            const parsed = JSON.parse(Plasmoid.configuration.weatherLocationsJson || "[]");
            savedLocations = Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            savedLocations = [];
        }
    }

    function switchToSystemLocation() {
        Plasmoid.configuration.weatherUseSystemLocation = true;
        refreshWeather(true);
    }

    function switchToManualLocation(index) {
        if (index < 0 || index >= savedLocations.length) {
            return;
        }
        Plasmoid.configuration.weatherActiveLocationIndex = index;
        Plasmoid.configuration.weatherUseSystemLocation = false;
        refreshWeather(true);
    }

    function resolveActiveLocationAndFetch(forceRelocate) {
        lookup++;
        errorMessage = "";
        parseSavedLocations();

        if (useSystemLocation) {
            if (!forceRelocate && systemLocationCache !== null) {
                activeLocation = systemLocationCache;
                fetchWeatherForActiveLocation();
                return;
            }
            isLocating = true;
            isLoading = true;
            gpsFallbackTimer.restart();
            positionSource.active = true;
            positionSource.update();
        } else {
            positionSource.active = false;
            gpsFallbackTimer.stop();
            isLocating = false;

            if (savedLocations.length === 0) {
                activeLocation = null;
                weatherData = null;
                isLoading = false;
                return;
            }
            let idx = Plasmoid.configuration.weatherActiveLocationIndex || 0;
            if (idx < 0 || idx >= savedLocations.length) {
                idx = 0;
            }
            const loc = savedLocations[idx];
            activeLocation = {
                name: loc.name || "",
                admin1: loc.admin1 || "",
                country: loc.country || "",
                latitude: loc.latitude,
                longitude: loc.longitude,
                source: "manual"
            };
            fetchWeatherForActiveLocation();
        }
    }

    function handleSystemCoordinates(lat, lon) {
        const asked = lookup;
        WeatherApi.reverseGeocode(lat, lon, resolvedLang, function(err, loc) {
            if (asked !== lookup) {
                return;
            }
            isLocating = false;
            const resolved = loc || {
                name: lat.toFixed(2) + ", " + lon.toFixed(2),
                admin1: "",
                country: "",
                latitude: lat,
                longitude: lon,
                source: "gps"
            };
            systemLocationCache = resolved;
            activeLocation = resolved;
            fetchWeatherForActiveLocation();
        });
    }

    function fallbackToIpLocation() {
        const asked = lookup;
        WeatherApi.fetchIpLocation(function(err, loc) {
            if (asked !== lookup) {
                return;
            }
            isLocating = false;
            if (err || !loc) {
                isLoading = false;
                errorMessage = tr("errLocation");
                return;
            }
            systemLocationCache = loc;
            activeLocation = loc;
            fetchWeatherForActiveLocation();
        });
    }

    function fetchWeatherForActiveLocation() {
        if (!activeLocation || activeLocation.latitude === undefined || activeLocation.longitude === undefined) {
            isLoading = false;
            return;
        }
        isLoading = true;
        errorMessage = "";
        const asked = lookup;
        WeatherApi.fetchWeather(activeLocation.latitude, activeLocation.longitude, function(err, data) {
            if (asked !== lookup) {
                return;
            }
            isLoading = false;
            if (err || !data) {
                errorMessage = tr("errNetwork");
                return;
            }
            weatherData = data;
            lastUpdated = new Date();
            errorMessage = "";
        });
    }

    function refreshWeather(forceRelocate) {
        resolveActiveLocationAndFetch(Boolean(forceRelocate));
    }

    Connections {
        target: Plasmoid.configuration
        function onWeatherUseSystemLocationChanged() {
            weather.refreshWeather(false);
        }
        function onWeatherLocationsJsonChanged() {
            weather.parseSavedLocations();
            if (!weather.useSystemLocation) {
                weather.refreshWeather(false);
            }
        }
        function onWeatherActiveLocationIndexChanged() {
            if (!weather.useSystemLocation) {
                weather.refreshWeather(false);
            }
        }
    }

    Component.onCompleted: refreshWeather(true)
}
