import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import "." as Local

// KStats' main.qml (https://github.com/oowl/kstats, MIT, see LICENSE.kstats) as a plain item:
// the sensors, history and helpers its pages read through "rootItem". In BlackBird HUD
// it lives in the System tab; the sensors only run while that tab is on screen.
Item {
    id: root

    // Sensors and history sampling run only while true
    property bool active: false
    // Whether the popup is open (some KStats parts check it)
    property bool expanded: active
    // Called before an external program opens
    signal closeRequested()
    function closePopup() {
        closeRequested();
    }

    property int sensorUpdateRate: 1000

    property alias cpuUsageSensor: cpuUsage
    property alias cpuCountSensor: cpuCount
    property alias cpuCoreCountSensor: cpuCoreCount
    property alias memoryUsageSensor: memoryUsage
    property alias diskUsageSensor: diskUsage
    property alias diskReadSensor: diskRead
    property alias diskWriteSensor: diskWrite
    property alias networkDownloadSensor: networkDownload
    property alias networkUploadSensor: networkUpload
    property int selectedTab: 0
    readonly property int historySampleLimit: 72
    readonly property int networkHistorySampleLimit: 48
    property var memoryUsageSamples: []
    property var networkUploadSamples: []
    property var networkDownloadSamples: []





    function sensorText(sensor) {
        if (!sensor || !sensor.enabled || sensor.sensorId.length === 0) {
            return i18nc("@info:status", "Off");
        }

        if (sensor.formattedValue && sensor.formattedValue.length > 0) {
            return sensor.formattedValue;
        }

        if (sensor.value !== undefined && sensor.value !== null && sensor.value !== "") {
            return String(sensor.value);
        }

        return i18nc("@info:status", "N/A");
    }

    function configString(value) {
        if (value === undefined || value === null) {
            return "";
        }
        return String(value);
    }

    function sensorPercent(sensor) {
        if (!sensor || !sensor.enabled) {
            return 0;
        }

        var value = Number(sensor.value);
        if (!isFinite(value)) {
            value = Number.parseFloat(sensor.formattedValue);
        }
        if (!isFinite(value)) {
            return 0;
        }

        if (sensor.maximum > 0 && sensor.maximum !== 100) {
            value = value / sensor.maximum * 100;
        }

        return Math.max(0, Math.min(100, value));
    }

    function sensorRateValue(sensor) {
        if (!sensor || !sensor.enabled) {
            return 0;
        }

        var value = Number(sensor.value);
        if (isFinite(value)) {
            return Math.max(0, value);
        }

        var text = String(sensor.formattedValue || "").trim();
        var match = text.match(/^([0-9.]+)\s*([KMGT]?i?B)\/s$/i);
        if (!match) {
            return Math.max(0, Number.parseFloat(text) || 0);
        }

        value = Number(match[1]);
        if (!isFinite(value)) {
            return 0;
        }

        var unit = match[2].toLowerCase();
        var multiplier = 1;
        if (unit === "kib" || unit === "kb") {
            multiplier = 1024;
        } else if (unit === "mib" || unit === "mb") {
            multiplier = 1048576;
        } else if (unit === "gib" || unit === "gb") {
            multiplier = 1073741824;
        } else if (unit === "tib" || unit === "tb") {
            multiplier = 1099511627776;
        }

        return Math.max(0, value * multiplier);
    }

    function appendSample(samples, value, limit, clampPercent) {
        var numeric = Number(value);
        if (!isFinite(numeric)) {
            numeric = 0;
        }
        numeric = clampPercent ? Math.max(0, Math.min(100, numeric)) : Math.max(0, numeric);

        var next = samples.slice(0);
        next.push(numeric);
        while (next.length > limit) {
            next.shift();
        }
        return next;
    }

    function sampleHistory() {
        root.memoryUsageSamples = root.appendSample(root.memoryUsageSamples,
            root.sensorPercent(root.memoryUsageSensor),
            root.historySampleLimit,
            true);
        root.networkUploadSamples = root.appendSample(root.networkUploadSamples,
            root.sensorRateValue(root.networkUploadSensor),
            root.networkHistorySampleLimit,
            false);
        root.networkDownloadSamples = root.appendSample(root.networkDownloadSamples,
            root.sensorRateValue(root.networkDownloadSensor),
            root.networkHistorySampleLimit,
            false);
    }


    function selectTab(tabIndex) {
        var parsed = Number(tabIndex);
        if (!isFinite(parsed)) {
            parsed = 0;
        }
        root.selectedTab = Math.max(0, Math.min(4, Math.round(parsed)));
    }


    function openSystemMonitor() {
        root.closePopup();
        systemMonitorLauncher.exec("plasma-systemmonitor >/dev/null 2>&1 &", function(result) {
            if (result.exitCode !== 0) {
                Qt.openUrlExternally("applications:org.kde.plasma-systemmonitor.desktop");
            }
        });
    }



    Local.RunCommand {
        id: systemMonitorLauncher
    }

    Sensors.Sensor {
        id: cpuUsage
        enabled: root.active
        sensorId: "cpu/all/usage"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: cpuCount
        sensorId: "cpu/all/cpuCount"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: cpuCoreCount
        sensorId: "cpu/all/coreCount"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: memoryUsage
        enabled: root.active
        sensorId: "memory/physical/usedPercent"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: diskUsage
        enabled: root.active
        sensorId: "disk/all/usedPercent"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: diskRead
        enabled: root.active
        sensorId: "disk/all/read"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: diskWrite
        enabled: root.active
        sensorId: "disk/all/write"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: networkDownload
        enabled: root.active
        sensorId: "network/all/download"
        updateRateLimit: root.sensorUpdateRate
    }

    Sensors.Sensor {
        id: networkUpload
        enabled: root.active
        sensorId: "network/all/upload"
        updateRateLimit: root.sensorUpdateRate
    }

    Timer {
        interval: Math.max(1000, root.sensorUpdateRate)
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.sampleHistory()
    }

}
