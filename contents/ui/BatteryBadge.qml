import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery

// Laptops: a battery icon as big as the header's buttons, then two lines: the charge with
// the time left, and whether it's plugged in and charging
HeaderBadge {
    id: badge

    readonly property int remaining: battery.smoothedRemainingMsec
    readonly property bool charging: battery.state === BatteryControlModel.Charging

    available: battery.hasInternalBatteries
    percent: battery.percent
    picture: "icon"
    // The theme's battery icons come in steps of ten
    iconName: {
        const step = Math.max(0, Math.min(100, Math.round(battery.percent / 10) * 10));
        const name = "battery-" + String(step).padStart(3, "0");
        return battery.pluggedIn ? name + "-charging" : name;
    }
    title: {
        const percentText = i18nc("Battery charge, e.g. 80%", "%1%", Math.round(battery.percent));
        if (remaining <= 0) {
            return percentText;
        }
        const time = KCoreAddons.Format.formatDuration(remaining, KCoreAddons.FormatTypes.HideSeconds);
        switch (battery.state) {
        case BatteryControlModel.Charging:
            return percentText + " · " + i18nc("Time until the battery is full", "%1 until full", time);
        case BatteryControlModel.Discharging:
            return percentText + " · " + i18nc("Battery time left", "%1 remaining", time);
        default:
            return percentText;
        }
    }
    subtitle: {
        switch (battery.state) {
        case BatteryControlModel.Charging:
            return i18n("Plugged in, charging");
        case BatteryControlModel.FullyCharged:
            return i18n("Plugged in, fully charged");
        default:
            return battery.pluggedIn ? i18n("Plugged in, not charging") : i18n("On battery");
        }
    }

    BatteryControlModel {
        id: battery
    }
}
