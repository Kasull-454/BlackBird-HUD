.pragma library

// From Modern Weather (see ../LICENSE.weather): its English, and Italian for BlackBird HUD in place of
// its Vietnamese

var STRINGS = {
    en: {
        appName: "Modern Weather",

        loading: "Loading weather...",
        locating: "Detecting location...",
        noLocation: "No location configured",
        noLocationHint: "Open widget settings to add a location or enable OS location.",
        openSettings: "Open Settings",
        refresh: "Refresh",
        retry: "Retry",
        updatedAt: "Updated {time}",
        systemLocation: "OS Location",
        switchLocation: "Switch location",

        feelsLike: "Feels like",
        humidity: "Humidity",
        wind: "Wind",
        pressure: "Pressure",
        uvIndex: "UV Index",
        visibility: "Visibility",
        sunrise: "Sunrise",
        sunset: "Sunset",
        highLow: "H: {high}  L: {low}",

        hourlyForecast: "Hourly Forecast",
        dailyForecast: "7-Day Forecast",
        today: "Today",
        now: "Now",

        uvLow: "Low",
        uvModerate: "Moderate",
        uvHigh: "High",
        uvVeryHigh: "Very High",
        uvExtreme: "Extreme",

        // Settings - Locations
        locationSource: "Location Source",
        useOsLocation: "Use operating system location",
        useOsLocationDesc: "Uses system geolocation (GeoClue2) with automatic network fallback.",
        searchCity: "Search city or place",
        searchPlaceholder: "e.g. Hanoi, Ho Chi Minh City, Tokyo, London...",
        searchButton: "Search",
        searching: "Searching...",
        noResults: "No matching locations found.",
        addLocation: "Add",
        savedLocations: "Saved Locations",
        noSavedLocations: "No manual locations saved yet. Search above or add coordinates manually.",
        setActive: "Use",
        activeBadge: "Active",
        remove: "Remove",
        manualCoordinates: "Add by coordinates",
        locationName: "Name",
        latitude: "Latitude",
        longitude: "Longitude",
        invalidCoordinates: "Please enter a name and valid latitude (-90..90) / longitude (-180..180).",

        // Settings - Units
        temperatureUnit: "Temperature",
        celsius: "Celsius (°C)",
        fahrenheit: "Fahrenheit (°F)",
        windSpeedUnit: "Wind Speed",
        kmh: "km/h",
        ms: "m/s",
        mph: "mph",
        kn: "knots",
        pressureUnit: "Pressure",
        hpa: "hPa",
        inhg: "inHg",
        mmhg: "mmHg",
        timeFormat: "Time Format",
        timeAuto: "System default",
        time24h: "24-hour",
        time12h: "12-hour",

        // Settings - General
        refreshInterval: "Auto-refresh interval",
        everyMinutes: "Every {n} minutes",
        everyHour: "Every 1 hour",

        // Errors
        errNetwork: "Unable to fetch weather data. Check your internet connection.",
        errLocation: "Could not detect OS location. Add a manual location in settings.",

        // WMO Weather Codes
        wmo_0: "Clear sky",
        wmo_1: "Mainly clear",
        wmo_2: "Partly cloudy",
        wmo_3: "Overcast",
        wmo_45: "Fog",
        wmo_48: "Rime fog",
        wmo_51: "Light drizzle",
        wmo_53: "Moderate drizzle",
        wmo_55: "Dense drizzle",
        wmo_56: "Light freezing drizzle",
        wmo_57: "Dense freezing drizzle",
        wmo_61: "Slight rain",
        wmo_63: "Moderate rain",
        wmo_65: "Heavy rain",
        wmo_66: "Light freezing rain",
        wmo_67: "Heavy freezing rain",
        wmo_71: "Slight snow",
        wmo_73: "Moderate snow",
        wmo_75: "Heavy snow",
        wmo_77: "Snow grains",
        wmo_80: "Slight rain showers",
        wmo_81: "Moderate rain showers",
        wmo_82: "Violent rain showers",
        wmo_85: "Slight snow showers",
        wmo_86: "Heavy snow showers",
        wmo_95: "Thunderstorm",
        wmo_96: "Thunderstorm with slight hail",
        wmo_99: "Thunderstorm with heavy hail",
        wmo_unknown: "Unknown",

        weekdaysShort: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
        windDirs: ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    },
    it: {
        appName: "Meteo",

        loading: "Caricamento del meteo...",
        locating: "Rilevamento della posizione...",
        noLocation: "Nessuna località impostata",
        noLocationHint: "Nelle impostazioni, aggiungi una località o usa la posizione del sistema.",
        openSettings: "Apri le impostazioni",
        refresh: "Aggiorna",
        retry: "Riprova",
        updatedAt: "Aggiornato alle {time}",
        systemLocation: "Posizione del sistema",
        switchLocation: "Cambia località",

        feelsLike: "Percepita",
        humidity: "Umidità",
        wind: "Vento",
        pressure: "Pressione",
        uvIndex: "Indice UV",
        visibility: "Visibilità",
        sunrise: "Alba",
        sunset: "Tramonto",
        highLow: "Max: {high}  Min: {low}",

        hourlyForecast: "Previsioni orarie",
        dailyForecast: "Previsioni a 7 giorni",
        today: "Oggi",
        now: "Ora",

        uvLow: "Basso",
        uvModerate: "Moderato",
        uvHigh: "Alto",
        uvVeryHigh: "Molto alto",
        uvExtreme: "Estremo",

        locationSource: "Posizione",
        useOsLocation: "Usa la posizione del sistema",
        useOsLocationDesc: "Usa la geolocalizzazione del sistema (GeoClue2), altrimenti quella dalla rete.",
        searchCity: "Cerca una città o un luogo",
        searchPlaceholder: "es. Roma, Milano, Palermo, Londra...",
        searchButton: "Cerca",
        searching: "Ricerca...",
        noResults: "Nessuna località trovata.",
        addLocation: "Aggiungi",
        savedLocations: "Località salvate",
        noSavedLocations: "Nessuna località salvata. Cercane una qui sopra o aggiungila con le coordinate.",
        setActive: "Usa",
        activeBadge: "In uso",
        remove: "Rimuovi",
        manualCoordinates: "Aggiungi con le coordinate",
        locationName: "Nome",
        latitude: "Latitudine",
        longitude: "Longitudine",
        invalidCoordinates: "Inserisci un nome, una latitudine (-90..90) e una longitudine (-180..180) valide.",

        temperatureUnit: "Temperatura",
        celsius: "Celsius (°C)",
        fahrenheit: "Fahrenheit (°F)",
        windSpeedUnit: "Velocità del vento",
        kmh: "km/h",
        ms: "m/s",
        mph: "mph",
        kn: "nodi",
        pressureUnit: "Pressione",
        hpa: "hPa",
        inhg: "inHg",
        mmhg: "mmHg",
        timeFormat: "Formato dell'ora",
        timeAuto: "Come nel sistema",
        time24h: "24 ore",
        time12h: "12 ore",

        refreshInterval: "Aggiornamento automatico",
        everyMinutes: "Ogni {n} minuti",
        everyHour: "Ogni ora",

        errNetwork: "Impossibile scaricare il meteo. Controlla la connessione a Internet.",
        errLocation: "Impossibile rilevare la posizione. Aggiungi una località nelle impostazioni.",

        wmo_0: "Sereno",
        wmo_1: "Prevalentemente sereno",
        wmo_2: "Parzialmente nuvoloso",
        wmo_3: "Coperto",
        wmo_45: "Nebbia",
        wmo_48: "Nebbia con brina",
        wmo_51: "Pioviggine debole",
        wmo_53: "Pioviggine moderata",
        wmo_55: "Pioviggine intensa",
        wmo_56: "Pioviggine gelata debole",
        wmo_57: "Pioviggine gelata intensa",
        wmo_61: "Pioggia debole",
        wmo_63: "Pioggia moderata",
        wmo_65: "Pioggia forte",
        wmo_66: "Pioggia gelata debole",
        wmo_67: "Pioggia gelata forte",
        wmo_71: "Neve debole",
        wmo_73: "Neve moderata",
        wmo_75: "Neve forte",
        wmo_77: "Neve granulosa",
        wmo_80: "Rovesci deboli",
        wmo_81: "Rovesci moderati",
        wmo_82: "Rovesci violenti",
        wmo_85: "Rovesci di neve deboli",
        wmo_86: "Rovesci di neve forti",
        wmo_95: "Temporale",
        wmo_96: "Temporale con grandine debole",
        wmo_99: "Temporale con grandine forte",
        wmo_unknown: "Sconosciuto",

        weekdaysShort: ["Dom", "Lun", "Mar", "Mer", "Gio", "Ven", "Sab"],
        windDirs: ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]
    }
};

function resolveLang(langSetting) {
    if (langSetting === "en") {
        return "en";
    }
    if (langSetting === "it") {
        return "it";
    }
    // Auto: detect OS locale, fallback to English
    try {
        var localeName = Qt.locale().name || "";
        if (localeName.toLowerCase().indexOf("it") === 0) {
            return "it";
        }
    } catch (e) {
        // Fallback to English if Qt.locale() is unavailable
    }
    return "en";
}

function t(key, langSetting, params) {
    var lang = resolveLang(langSetting);
    var dict = STRINGS[lang] || STRINGS.en;
    var text = dict[key];
    if (text === undefined) {
        text = STRINGS.en[key];
    }
    if (text === undefined) {
        return key;
    }
    if (params && typeof text === "string") {
        for (var k in params) {
            if (params.hasOwnProperty(k)) {
                text = text.replace(new RegExp("\\{" + k + "\\}", "g"), String(params[k]));
            }
        }
    }
    return text;
}

function weatherDescription(wmoCode, langSetting) {
    var key = "wmo_" + wmoCode;
    var lang = resolveLang(langSetting);
    var dict = STRINGS[lang] || STRINGS.en;
    if (dict[key] !== undefined) {
        return dict[key];
    }
    return t("wmo_unknown", langSetting);
}

function weekdayShort(isoDateStr, langSetting) {
    if (!isoDateStr) {
        return "";
    }
    // Parse YYYY-MM-DD in local time to avoid UTC off-by-one shifts
    var parts = isoDateStr.split("-");
    if (parts.length < 3) {
        return isoDateStr;
    }
    var d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
    var lang = resolveLang(langSetting);
    var list = (STRINGS[lang] || STRINGS.en).weekdaysShort;
    return list[d.getDay()] || "";
}

function windDirection(degrees, langSetting) {
    if (degrees === undefined || degrees === null || isNaN(degrees)) {
        return "";
    }
    var lang = resolveLang(langSetting);
    var dirs = (STRINGS[lang] || STRINGS.en).windDirs;
    var idx = Math.round(((degrees % 360) + 360) % 360 / 45) % 8;
    return dirs[idx];
}

function uvLevel(uvValue, langSetting) {
    if (uvValue === undefined || uvValue === null || isNaN(uvValue)) {
        return "";
    }
    if (uvValue < 3) return t("uvLow", langSetting);
    if (uvValue < 6) return t("uvModerate", langSetting);
    if (uvValue < 8) return t("uvHigh", langSetting);
    if (uvValue < 11) return t("uvVeryHigh", langSetting);
    return t("uvExtreme", langSetting);
}
