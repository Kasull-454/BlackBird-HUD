import QtQuick
import org.kde.coreaddons as KCoreAddons
import org.kde.ksysguard.sensors as Sensors

// Text only: CPU usage and RAM in use on the first line, GPU usage and VRAM in use on the
// second. Read from ksystemstats, like the System Monitor widgets, while the popup is open.
HeaderBadge {
    id: badge

    picture: "none"
    available: cpu.status === Sensors.Sensor.Status.Ready
    title: {
        const parts = [i18nc("CPU usage, e.g. CPU 12%", "CPU %1%", Math.round(Number(cpu.value) || 0))];
        if (Number(ramTotal.value) > 0) {
            parts.push(i18nc("Memory in use, e.g. RAM 9.3 GiB of 31.2 GiB", "RAM %1 of %2",
                KCoreAddons.Format.formatByteSize(Number(ramUsed.value), 1), KCoreAddons.Format.formatByteSize(Number(ramTotal.value), 1)));
        }
        return parts.join(" · ");
    }
    subtitle: {
        if (gpu.status !== Sensors.Sensor.Status.Ready) {
            return "";
        }
        const parts = [i18nc("GPU usage, e.g. GPU 5%", "GPU %1%", Math.round(Number(gpu.value) || 0))];
        if (Number(vramTotal.value) > 0) {
            parts.push(i18nc("Video memory in use, e.g. VRAM 1.2 GiB of 8.0 GiB", "VRAM %1 of %2",
                KCoreAddons.Format.formatByteSize(Number(vramUsed.value), 1), KCoreAddons.Format.formatByteSize(Number(vramTotal.value), 1)));
        }
        return parts.join(" · ");
    }

    // Only while the popup is open
    readonly property bool live: root.open

    Sensors.Sensor {
        id: cpu
        sensorId: "cpu/all/usage"
        enabled: badge.live
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: ramUsed
        sensorId: "memory/physical/used"
        enabled: badge.live
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: ramTotal
        sensorId: "memory/physical/total"
        updateRateLimit: 10000
    }
    Sensors.Sensor {
        id: gpu
        sensorId: "gpu/all/usage"
        enabled: badge.live
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: vramUsed
        sensorId: "gpu/all/usedVram"
        enabled: badge.live
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: vramTotal
        sensorId: "gpu/all/totalVram"
        updateRateLimit: 10000
    }
}
