import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

// The data side of Battery & Power Graph by Johnny (see LICENSE.powergraph), taken from its
// main.qml without what only a panel widget needs (compact view, tooltip, settings window).
// It keeps polling while the Power Mode tile is shown, so the history is there when its page
// (pages/PowerPage.qml) opens.
Item {
    id: graph

    // Its settings, at the original widget's defaults
    property int refreshInterval: 1
    property int historyMinutes: 10
    property string raplSource: "none"
    property alias statsModel: statsModel

    // ── Config ───────────────────────────────────────────────────────
    readonly property int refreshMs: graph.refreshInterval * 1000
    readonly property int maxDataPoints: Math.max(10,
        Math.floor(graph.historyMinutes * 60 / graph.refreshInterval))
    // Battery% & temp: 10× retention window, sampled 1/10 as often → same array length
    readonly property int maxDataPointsLong: maxDataPoints
    readonly property int graphHeight: 180
    readonly property int graphWidth: 360
    readonly property bool showBatteryPercentage: false  // Show/hide battery percentage in compact mode / 紧凑模式下显示/隐藏电池百分比

    // ── Semantic colors ──────────────────────────────────────────────
    readonly property color colorBattery:    Kirigami.Theme.positiveTextColor
    readonly property color colorBatteryLow: Kirigami.Theme.negativeTextColor
    readonly property color colorBatteryMid: Kirigami.Theme.neutralTextColor
    readonly property color colorPower:      Kirigami.Theme.highlightColor
    readonly property color colorCharging:   Kirigami.Theme.positiveTextColor
    readonly property color colorPluggedAC:  "#4a90e2"  // blue for AC plugged but not charging / 蓝色表示接通电源但未充电
    readonly property color colorTemp:       "#ff8844"  // warm orange for temperature
    readonly property color colorText:       Kirigami.Theme.disabledTextColor
    readonly property color colorTextBright: Kirigami.Theme.textColor
    readonly property color colorGrid:       Qt.rgba(Kirigami.Theme.textColor.r,
                                                      Kirigami.Theme.textColor.g,
                                                      Kirigami.Theme.textColor.b, 0.1)
    readonly property color colorGridAccent: Qt.rgba(Kirigami.Theme.highlightColor.r,
                                                      Kirigami.Theme.highlightColor.g,
                                                      Kirigami.Theme.highlightColor.b, 0.2)
    readonly property color colorCardBg:     Qt.rgba(Kirigami.Theme.backgroundColor.r,
                                                      Kirigami.Theme.backgroundColor.g,
                                                      Kirigami.Theme.backgroundColor.b, 0.3)

    // ── Data state ───────────────────────────────────────────────────
    property int pollCounter: 0   // counts poll cycles; battery% & temp sample every 10th
    property var batteryHistory: []
    // powerHistory stores tuples {v, c, p} = {batteryWatts, charging?, systemWatts at sample time}.
    // Historical points are frozen at the source that was active when sampled — switching
    // source only affects new samples and the live readouts.
    property var powerHistory: []
    property var tempHistory: []
    property real currentBattery: -1
    property real currentPower: 0.0
    property real currentTemp: -1       // °C, -1 = unavailable
    property bool isCharging: false
    property bool acPlugged: false
    property bool hasBattery: true
    property string batteryStatus: "Unknown"
    property real maxPowerSeen: 25.0
    property real maxTempSeen: 60.0     // auto-scales
    property string timeToEmpty: ""
    property string timeToFull: ""
    property real designCapacity: 0
    property real fullCapacity: 0
    property real batteryHealth: 0
    property int cycleCount: -1

    // ── RAPL system-power: PSYS + package, user-selectable ────────────
    // Both readings are sampled every poll; the user picks which one drives
    // currentSystemWatts via the raplSource config (psys|package|none).
    property real lastPsysEnergyUj: -1
    property real lastPsysTs: -1
    property real psysMaxUj: -1
    property real psysWatts: -1            // derived from PSYS deltas; -1 = no reading
    property string psysStatus: "unavailable"  // "ok" | "locked" | "unavailable"

    property real lastPkgEnergyUj: -1
    property real lastPkgTs: -1
    property real pkgMaxUj: -1
    property real pkgWatts: -1
    property string pkgStatus: "unavailable"

    // User-selected source label and resolved watts.
    readonly property string activeRaplSource: graph.raplSource || "none"
    readonly property real currentSystemWatts: {
        if (activeRaplSource === "psys") return psysWatts;
        if (activeRaplSource === "package") return pkgWatts;
        return -1;  // "none" → overlay disabled
    }
    readonly property string activeRaplStatus: {
        if (activeRaplSource === "psys") return psysStatus;
        if (activeRaplSource === "package") return pkgStatus;
        return "disabled";
    }
    property int viewMode: 1            // 0 = battery%, 1 = power, 2 = temp
    property string currentProfile: ""   // power-profiles-daemon active profile
    property var availableProfiles: []   // list of available profiles
    property bool ppdAvailable: false    // whether net.hadess.PowerProfiles D-Bus service is present
    property string tunedProfile: ""      // TuneD active profile
    property var tunedProfiles: []        // list of {name, desc} objects
    property var tunedProfileNames: []    // just names for setTunedProfile
    property var tunedDisplayNames: []    // "name - description" for combobox display
    property bool tunedAvailable: false   // whether tuned-adm is present
    property bool tunedSwitching: false   // true while user-initiated switch is in flight
    // Bump this to signal the graph to repaint (avoids cross-scope id refs)
    property int dataVersion: 0

    // ── Shell command ────────────────────────────────────────────────
    readonly property string pollCommand: {
        // The poll script, next to this file
        var scriptDir = decodeURIComponent(Qt.resolvedUrl("battery-poll.sh").toString().replace("file://", ""));
        return "bash '" + scriptDir.replace(/'/g, "'\\''") + "'";
    }


    // ── Executable data source ───────────────────────────────────────
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            var stdout = data["stdout"] || "";
            executable.disconnectSource(sourceName);

            if (stdout.trim() === "") return;

            try {
                var parsed = JSON.parse(stdout.trim());

                graph.currentBattery = (parsed.battery_pct !== undefined) ? parsed.battery_pct : -1;
                graph.currentPower = (parsed.power_watts !== undefined) ? parsed.power_watts : 0;
                graph.isCharging = parsed.charging || false;
                graph.acPlugged = parsed.ac_online || false;
                graph.hasBattery = parsed.has_battery !== undefined ? parsed.has_battery : (graph.currentBattery >= 0);
                graph.batteryStatus = parsed.status || "Unknown";
                graph.timeToEmpty = parsed.time_to_empty || "";
                graph.timeToFull = parsed.time_to_full || "";
                graph.designCapacity = parsed.design_capacity || 0;
                graph.fullCapacity = parsed.full_capacity || 0;
                graph.cycleCount = (parsed.cycle_count !== undefined) ? parsed.cycle_count : -1;
                graph.currentTemp = (parsed.temp_celsius !== undefined) ? parsed.temp_celsius : -1;

                // RAPL — diff μJ against previous sample for watts.
                // PSYS and package are tracked independently; user config picks which
                // drives the displayed `currentSystemWatts`.
                var nowTs = (parsed.poll_ts !== undefined) ? parsed.poll_ts : -1;

                graph.psysStatus = parsed.psys_status || "unavailable";
                graph.psysMaxUj = (parsed.psys_max_uj !== undefined) ? parsed.psys_max_uj : -1;
                var psysE = (parsed.psys_energy_uj !== undefined) ? parsed.psys_energy_uj : -1;
                if (psysE >= 0 && nowTs > 0 && graph.lastPsysEnergyUj >= 0 && graph.lastPsysTs > 0) {
                    var pdt = nowTs - graph.lastPsysTs;
                    var pde = psysE - graph.lastPsysEnergyUj;
                    if (pde < 0 && graph.psysMaxUj > 0) pde += graph.psysMaxUj;
                    if (pdt > 0 && pde >= 0) graph.psysWatts = pde / pdt / 1000000;
                } else if (psysE < 0) {
                    graph.psysWatts = -1;
                }
                graph.lastPsysEnergyUj = psysE;
                graph.lastPsysTs = nowTs;

                graph.pkgStatus = parsed.pkg_status || "unavailable";
                graph.pkgMaxUj = (parsed.pkg_max_uj !== undefined) ? parsed.pkg_max_uj : -1;
                var pkgE = (parsed.pkg_energy_uj !== undefined) ? parsed.pkg_energy_uj : -1;
                if (pkgE >= 0 && nowTs > 0 && graph.lastPkgEnergyUj >= 0 && graph.lastPkgTs > 0) {
                    var kdt = nowTs - graph.lastPkgTs;
                    var kde = pkgE - graph.lastPkgEnergyUj;
                    if (kde < 0 && graph.pkgMaxUj > 0) kde += graph.pkgMaxUj;
                    if (kdt > 0 && kde >= 0) graph.pkgWatts = kde / kdt / 1000000;
                } else if (pkgE < 0) {
                    graph.pkgWatts = -1;
                }
                graph.lastPkgEnergyUj = pkgE;
                graph.lastPkgTs = nowTs;

                // Power profile
                var pp = parsed.power_profile || "";
                graph.currentProfile = pp;
                var pa = parsed.profiles_available || "";
                if (pa !== "") {
                    graph.availableProfiles = pa.split(",").filter(function(s) { return s !== ""; });
                    graph.ppdAvailable = true;
                } else if (pp !== "") {
                    // D-Bus service is running (we got ActiveProfile) but couldn't parse Profiles list
                    // Fall back to standard profiles
                    graph.availableProfiles = ["power-saver", "balanced", "performance"];
                    graph.ppdAvailable = true;
                } else {
                    graph.availableProfiles = [];
                    graph.ppdAvailable = false;
                }

                // TuneD profiles
                var tp = parsed.tuned_profile || "";
                // Clear user-switching lock once the daemon confirms the new profile
                if (tp !== "" && tp !== graph.tunedProfile && graph.tunedSwitching) {
                    graph.tunedSwitching = false;
                }
                graph.tunedProfile = tp;
                var ta = parsed.tuned_available || "";
                if (ta !== "") {
                    var entries = ta.split("|").filter(function(s) { return s.trim() !== ""; });
                    var names = [];
                    var display = [];
                    for (var ti = 0; ti < entries.length; ti++) {
                        var parts = entries[ti].split(/ {2,}- /);  // split on "  - " (2+ spaces then dash)
                        var pname = parts[0].trim();
                        var pdesc = parts.length > 1 ? parts[1].trim() : "";
                        names.push(pname);
                        display.push(pdesc ? pname + " — " + pdesc : pname);
                    }
                    graph.tunedProfileNames = names;
                    graph.tunedDisplayNames = display;
                    graph.tunedAvailable = true;
                } else {
                    graph.tunedProfileNames = [];
                    graph.tunedDisplayNames = [];
                    graph.tunedAvailable = (tp !== "");
                }

                if (graph.designCapacity > 0 && graph.fullCapacity > 0) {
                    graph.batteryHealth = (graph.fullCapacity / graph.designCapacity) * 100;
                }

                // Power history: every poll cycle, tuple {v, c, p}
                var ph = graph.powerHistory.slice();
                ph.push({ v: graph.currentPower, c: graph.isCharging, p: graph.currentSystemWatts });
                if (ph.length > graph.maxDataPoints) ph.shift();
                graph.powerHistory = ph;

                // Battery% & temp: sample every 10th poll for 10× longer retention
                graph.pollCounter++;
                if (graph.pollCounter % 10 === 0) {
                    if (graph.currentBattery >= 0) {
                        var bh = graph.batteryHistory.slice();
                        bh.push(graph.currentBattery);
                        if (bh.length > graph.maxDataPointsLong) bh.shift();
                        graph.batteryHistory = bh;
                    }

                    if (graph.currentTemp >= 0) {
                        var th = graph.tempHistory.slice();
                        th.push(graph.currentTemp);
                        if (th.length > graph.maxDataPointsLong) th.shift();
                        graph.tempHistory = th;
                    }
                }

                // Auto-scale considers both RAPL sources so switching doesn't clip history.
                var peak = Math.max(graph.currentPower, graph.psysWatts, graph.pkgWatts);
                if (peak > graph.maxPowerSeen) {
                    graph.maxPowerSeen = Math.ceil(peak / 5) * 5 + 5;
                }
                if (graph.currentTemp > graph.maxTempSeen) {
                    graph.maxTempSeen = Math.ceil(graph.currentTemp / 10) * 10 + 10;
                }

                updateStatsModel();
                // Signal the graph to repaint via dataVersion bump
                graph.dataVersion++;

            } catch (e) {
                console.log("BatteryGraph: parse error: " + e + " | raw: " + stdout);
            }
        }
    }

    function execCommand() {
        executable.connectSource(graph.pollCommand);
    }

    // ── Profile setter (separate source so it doesn't collide with poll) ─
    Plasma5Support.DataSource {
        id: profileSetter
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            profileSetter.disconnectSource(sourceName);
            // Re-poll immediately to update the displayed profile
            graph.execCommand();
        }
    }

    function setProfile(profileName) {
        // Defense-in-depth: only accept names from the parsed available list before
        // building a shell command, so profile strings can't reach the shell unvetted.
        if (graph.availableProfiles.indexOf(profileName) < 0) return;
        profileSetter.connectSource(
            "if command -v powerprofilesctl >/dev/null 2>&1; then " +
            "powerprofilesctl set " + profileName + "; else " +
            "gdbus call --system --dest net.hadess.PowerProfiles " +
            "--object-path /net/hadess/PowerProfiles " +
            "--method org.freedesktop.DBus.Properties.Set net.hadess.PowerProfiles ActiveProfile " +
            "\"<string '" + profileName + "'>\"" +
            "; fi");
    }

    // ── TuneD profile setter (requires root via pkexec) ──────────────
    Plasma5Support.DataSource {
        id: tunedSetter
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            tunedSetter.disconnectSource(sourceName);
            graph.execCommand();
        }
    }

    function setTunedProfile(profileName) {
        // Defense-in-depth: same whitelist pattern as setProfile.
        if (graph.tunedProfileNames.indexOf(profileName) < 0) return;
        tunedSetter.connectSource("tuned-adm profile " + profileName);
    }

    // ── Timer ────────────────────────────────────────────────────────
    Timer {
        id: pollTimer
        interval: graph.refreshMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: graph.execCommand()
    }

    // ── Stats model ──────────────────────────────────────────────────
    ListModel { id: statsModel }

    function updateStatsModel() {
        statsModel.clear();
        statsModel.append({ label: i18n("Battery"),
            value: graph.currentBattery >= 0 ? Math.round(graph.currentBattery) + "%" : i18nc("Not available", "N/A"),
            accent: graph.batteryColor(graph.currentBattery).toString() });
        statsModel.append({ label: i18n("Status"),
            value: graph.isCharging ? "⚡ " + i18n("Charging") : (graph.acPlugged ? i18n("Plugged In") : i18n("Discharging")),
            accent: graph.isCharging ? graph.colorCharging.toString() : "" });
        statsModel.append({ label: i18n("Temperature"),
            value: graph.currentTemp >= 0 ? graph.currentTemp.toFixed(1) + " °C" : i18nc("Not available", "N/A"),
            accent: graph.currentTemp >= 0 ? graph.tempColor(graph.currentTemp).toString() : "" });
        statsModel.append({ label: i18n("Cycle Count"),
            value: graph.cycleCount >= 0 ? graph.cycleCount.toString() : i18nc("Not available", "N/A"),
            accent: "" });
    }

    // The battery's state from sysfs, in words
    function statusText(s) {
        if (s === "Charging") return i18n("Charging");
        if (s === "Discharging") return i18n("Discharging");
        if (s === "Full") return i18n("Full");
        if (s === "Not charging") return i18n("Not charging");
        return i18n("Unknown");
    }

    // ── Helpers ──────────────────────────────────────────────────────
    function profileLabel(p) {
        if (p === "power-saver") return i18n("Power Save");
        if (p === "balanced") return i18n("Balanced");
        if (p === "performance") return i18n("Performance");
        return p;
    }
    function batteryColor(pct) {
        if (pct < 0) return graph.colorText;
        if (pct <= 20) return graph.colorBatteryLow;
        if (pct <= 40) return graph.colorBatteryMid;
        return graph.colorBattery;
    }

    function batteryColorObj(pct) {
        var c;
        if (pct <= 20) { c = graph.colorBatteryLow; return { r: c.r, g: c.g, b: c.b }; }
        if (pct <= 40) { c = graph.colorBatteryMid;  return { r: c.r, g: c.g, b: c.b }; }
        c = graph.colorBattery; return { r: c.r, g: c.g, b: c.b };
    }

    // Temperature color: cool (green) → warm (orange) → hot (red)
    function tempColor(deg) {
        if (deg < 0) return graph.colorText;
        if (deg <= 35) return graph.colorBattery;       // cool — green
        if (deg <= 45) return graph.colorTemp;           // warm — orange
        return graph.colorBatteryLow;                    // hot — red
    }

    function tempColorObj(deg) {
        var c = graph.tempColor(deg);
        return { r: c.r, g: c.g, b: c.b };
    }

    Component.onCompleted: {
        updateStatsModel();
    }
}
