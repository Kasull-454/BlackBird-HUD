import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Battery & Power Graph by Johnny (see powergraph/LICENSE.powergraph), opened from the Power
// Mode tile: its full view, as in the original widget. The data comes from
// powergraph/PowerGraphData.qml, which keeps running while the tile is shown.
Item {
    id: page

    readonly property var graph: root.powerGraph

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: i18n("Battery and Power")
    readonly property string subtitle: graph && graph.currentProfile !== "" ? graph.profileLabel(graph.currentProfile) : ""
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: graph !== null

    ColumnLayout {
        id: fullRep
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing * 2

        // Whether there's enough room below the graph for stats
        readonly property bool showStats: fullRep.height > graph.graphHeight + 180

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing * 2

            Item {
                width: 32; height: 32
                Rectangle {
                    anchors.centerIn: parent
                    width: 28; height: 28; radius: 14
                    color: "transparent"
                    border.color: graph.isCharging ? graph.colorCharging : graph.batteryColor(graph.currentBattery)
                    border.width: 2; opacity: 0.4
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 22; height: 22
                    source: !graph.hasBattery
                        ? "ac-adapter"
                        : (graph.isCharging ? "battery-charging" : "battery-full")
                    color: graph.isCharging ? graph.colorCharging : graph.batteryColor(graph.currentBattery)
                }
            }

            ColumnLayout {
                spacing: 0
                PlasmaExtras.Heading {
                    text: i18n("Power Monitor")
                    level: 4
                }
                PlasmaComponents.Label {
                    text: graph.statusText(graph.batteryStatus)
                    font: Kirigami.Theme.smallFont
                    color: graph.isCharging ? graph.colorCharging : graph.colorText
                }
            }

            Item { Layout.fillWidth: true }

            ColumnLayout {
                id: headlineCol
                spacing: 0
                // In Power view, prefer the selected system reading over the battery
                // wattage so the big number is non-redundant with the sublabel.
                readonly property bool powerShowsSystem: graph.viewMode === 1 && graph.currentSystemWatts >= 0

                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignRight
                    text: graph.viewMode === 0
                        ? (graph.currentBattery >= 0 ? Math.round(graph.currentBattery) + "%" : i18nc("Not available", "N/A"))
                        : graph.viewMode === 1
                        ? (headlineCol.powerShowsSystem
                            ? graph.currentSystemWatts.toFixed(1) + "W"
                            : graph.currentPower.toFixed(1) + "W")
                        : (graph.currentTemp >= 0 ? graph.currentTemp.toFixed(1) + "°C" : i18nc("Not available", "N/A"))
                    font.pixelSize: 22
                    font.weight: Font.Bold
                    font.family: "monospace"
                    color: graph.viewMode === 0
                        ? graph.batteryColor(graph.currentBattery)
                        : graph.viewMode === 1
                        ? (headlineCol.powerShowsSystem ? graph.colorTextBright : graph.colorPower)
                        : graph.tempColor(graph.currentTemp)
                }
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignRight
                    text: {
                        var bits = [];
                        if (graph.hasBattery) {
                            if (graph.isCharging) {
                                bits.push("⚡ " + i18nc("Watts into the battery", "%1 W → battery", graph.currentPower.toFixed(1)));
                                if (graph.timeToFull !== "") bits.push(i18nc("Time until the battery is full", "full in %1", graph.timeToFull));
                            } else {
                                bits.push(i18nc("Watts drawn from the battery", "%1 W load", graph.currentPower.toFixed(1)));
                                if (graph.timeToEmpty !== "") bits.push(i18nc("Battery time left", "%1 left", graph.timeToEmpty));
                            }
                        } else if (graph.currentSystemWatts >= 0) {
                            // No battery: still want a sublabel to give context to the big number.
                            bits.push(graph.activeRaplSource === "package" ? i18n("CPU package power") : i18n("Platform power"));
                        }
                        return bits.join(" · ");
                    }
                    font: Kirigami.Theme.smallFont
                    color: graph.colorText
                }

                // Hover tooltip explaining what the big number represents in each view.
                HoverHandler { id: headlineHover }
                QQC2.ToolTip.visible: headlineHover.hovered
                QQC2.ToolTip.delay: 400
                QQC2.ToolTip.text: {
                    if (graph.viewMode === 0)
                        return i18n("Battery charge level (%) from /sys/class/power_supply/BAT*/capacity.");
                    if (graph.viewMode === 2)
                        return i18n("Battery temperature (°C) from sysfs / thermal zone.");
                    // Power view
                    if (headlineCol.powerShowsSystem) {
                        if (graph.activeRaplSource === "psys")
                            return i18n("System power (RAPL PSYS) — whole-platform reading. Note: PSYS scope is firmware-defined and on some Intel CPUs under-reports. Switch source in Configure if it looks off.");
                        return i18n("CPU package power (RAPL package-0) — CPU + iGPU only, excludes display, RAM, NIC, etc. Whole-system draw is not measurable on this hardware; battery power_now reflects total when discharging.");
                    }
                    if (graph.isCharging)
                        return i18n("Power flowing into the battery (charge rate). Wall draw is higher due to system consumption + charger losses.");
                    if (graph.activeRaplStatus === "locked")
                        return i18n("Battery load. System (RAPL) power is locked to root on this kernel — see Configure for the unlock recipe.");
                    return i18n("Battery load — total power being delivered from the cells to the system.");
                }
            }
        }

        // Tab bar
        PlasmaComponents.TabBar {
            Layout.fillWidth: true
            PlasmaComponents.TabButton {
                text: i18n("Power (W)")
                checked: graph.viewMode === 1
                onClicked: { graph.viewMode = 1; graphCanvas.requestPaint(); }
            }
            PlasmaComponents.TabButton {
                text: i18n("Battery %")
                checked: graph.viewMode === 0
                onClicked: { graph.viewMode = 0; graphCanvas.requestPaint(); }
            }
            PlasmaComponents.TabButton {
                text: i18n("Temp (°C)")
                checked: graph.viewMode === 2
                enabled: graph.currentTemp >= 0
                onClicked: { graph.viewMode = 2; graphCanvas.requestPaint(); }
            }
        }

        // Graph
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            Layout.preferredHeight: graph.graphHeight
            color: graph.colorCardBg
            radius: Kirigami.Units.smallSpacing
            border.color: graph.colorGrid
            border.width: 1
            clip: true

            Canvas {
                id: graphCanvas
                anchors.fill: parent
                anchors.margins: 1

                // Repaint when data arrives or theme changes
                property int watchVersion: graph.dataVersion
                onWatchVersionChanged: requestPaint()
                property color themeText: graph.colorText
                onThemeTextChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d");
                    var w = width, h = height;
                    var pad = { top: 12, right: 10, bottom: 22, left: 38 };
                    var gw = w - pad.left - pad.right;
                    var gh = h - pad.top - pad.bottom;
                    ctx.clearRect(0, 0, w, h);

                    // Grid
                    ctx.strokeStyle = graph.colorGrid.toString();
                    ctx.lineWidth = 0.5;
                    var i, y, val, x;
                    for (i = 0; i <= 4; i++) {
                        y = pad.top + (gh / 4) * i;
                        ctx.beginPath();
                        ctx.moveTo(pad.left, y);
                        ctx.lineTo(pad.left + gw, y);
                        ctx.stroke();
                    }

                    // Y-axis
                    ctx.fillStyle = graph.colorText.toString();
                    ctx.font = "9px monospace";
                    ctx.textAlign = "right";
                    ctx.textBaseline = "middle";
                    var maxVal = graph.viewMode === 0 ? 100 : graph.viewMode === 1 ? graph.maxPowerSeen : graph.maxTempSeen;
                    var minVal = graph.viewMode === 2 ? 20 : 0;
                    var unit = graph.viewMode === 0 ? "%" : graph.viewMode === 1 ? "W" : "°C";
                    for (i = 0; i <= 4; i++) {
                        val = maxVal - (maxVal - minVal) * (i / 4);
                        y = pad.top + (gh / 4) * i;
                        ctx.fillText(val.toFixed(graph.viewMode === 0 ? 0 : graph.viewMode === 2 ? 0 : 1) + unit, pad.left - 4, y);
                    }

                    // X-axis
                    ctx.textAlign = "center";
                    ctx.textBaseline = "top";
                    var data = graph.viewMode === 0 ? graph.batteryHistory
                             : graph.viewMode === 1 ? graph.powerHistory
                             : graph.tempHistory;
                    var numPoints = data.length;
                    // Battery% & temp are sampled 10× less often
                    var intervalSec = graph.viewMode === 1
                        ? graph.refreshInterval
                        : graph.refreshInterval * 10;

                    var maxPts = graph.viewMode === 1 ? graph.maxDataPoints : graph.maxDataPointsLong;
                    if (numPoints > 1) {
                        var labels = [0, Math.floor(numPoints * 0.25), Math.floor(numPoints * 0.5),
                                      Math.floor(numPoints * 0.75), numPoints - 1];
                        for (var li = 0; li < labels.length; li++) {
                            var idx = labels[li];
                            if (idx < numPoints) {
                                x = pad.left + (idx / (maxPts - 1)) * gw;
                                var secsAgo = (numPoints - 1 - idx) * intervalSec;
                                var label;
                                if (secsAgo === 0) label = "now";
                                else if (secsAgo < 60) label = "-" + secsAgo + "s";
                                else label = "-" + Math.floor(secsAgo / 60) + "m";
                                ctx.fillText(label, x, pad.top + gh + 4);
                            }
                        }
                    }

                    if (numPoints < 2) {
                        ctx.fillStyle = graph.colorText.toString();
                        ctx.font = "11px sans-serif";
                        ctx.textAlign = "center";
                        ctx.textBaseline = "middle";
                        ctx.fillText(i18np("Collecting data… (%1 sample)", "Collecting data… (%1 samples)", numPoints), w / 2, h / 2);
                        return;
                    }

                    // Power mode stores tuples {v, c, p}; battery%/temp are flat numbers.
                    var isPower = graph.viewMode === 1;
                    var values = new Array(numPoints);
                    var charging = isPower ? new Array(numPoints) : null;
                    var psysVals = isPower ? new Array(numPoints) : null;
                    var hasPsys = false;
                    for (i = 0; i < numPoints; i++) {
                        if (isPower) {
                            values[i] = data[i].v;
                            charging[i] = data[i].c;
                            psysVals[i] = data[i].p;
                            if (psysVals[i] >= 0) hasPsys = true;
                        } else {
                            values[i] = data[i];
                        }
                    }

                    // Pick the headline (current-state) color for area/dot.
                    var lineColor, cObj;
                    if (graph.viewMode === 0) {
                        lineColor = graph.batteryColor(graph.currentBattery).toString();
                        cObj = graph.batteryColorObj(graph.currentBattery);
                    } else if (isPower) {
                        // Charging → green (matches battery icon); discharging → highlight.
                        var primary = graph.isCharging ? graph.colorCharging : graph.colorPower;
                        lineColor = primary.toString();
                        cObj = { r: primary.r, g: primary.g, b: primary.b };
                    } else {
                        lineColor = graph.tempColor(graph.currentTemp).toString();
                        cObj = graph.tempColorObj(graph.currentTemp);
                    }

                    // Area gradient (uses current-state color)
                    var gradient = ctx.createLinearGradient(0, pad.top, 0, pad.top + gh);
                    gradient.addColorStop(0, Qt.rgba(cObj.r, cObj.g, cObj.b, 0.3));
                    gradient.addColorStop(1, Qt.rgba(cObj.r, cObj.g, cObj.b, 0.02));

                    function px(i) { return pad.left + (i / (maxPts - 1)) * gw; }
                    function py(v) {
                        var clamped = Math.max(minVal, Math.min(maxVal, v));
                        return pad.top + gh - ((clamped - minVal) / (maxVal - minVal)) * gh;
                    }

                    // Area
                    ctx.beginPath();
                    for (i = 0; i < numPoints; i++) {
                        x = px(i); y = py(values[i]);
                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                    }
                    var lastX = px(numPoints - 1);
                    ctx.lineTo(lastX, pad.top + gh);
                    ctx.lineTo(pad.left, pad.top + gh);
                    ctx.closePath();
                    ctx.fillStyle = gradient;
                    ctx.fill();

                    // Line — segmented in power mode by charging state, single-color elsewhere.
                    // Drawn before the PSYS overlay so the system line sits on top.
                    ctx.lineWidth = 1.5;
                    if (isPower) {
                        var dischargeColor = graph.colorPower.toString();
                        var chargeColor = graph.colorCharging.toString();
                        // Walk runs of identical charging state and stroke each as one path.
                        var runStart = 0;
                        for (i = 1; i <= numPoints; i++) {
                            if (i === numPoints || charging[i] !== charging[runStart]) {
                                ctx.beginPath();
                                // Anchor segment to the previous run's last point so there's no gap.
                                var startIdx = runStart === 0 ? 0 : runStart - 1;
                                ctx.moveTo(px(startIdx), py(values[startIdx]));
                                for (var j = runStart; j < i; j++) {
                                    ctx.lineTo(px(j), py(values[j]));
                                }
                                ctx.strokeStyle = charging[runStart] ? chargeColor : dischargeColor;
                                ctx.stroke();
                                runStart = i;
                            }
                        }
                    } else {
                        ctx.beginPath();
                        for (i = 0; i < numPoints; i++) {
                            x = px(i); y = py(values[i]);
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                        }
                        ctx.strokeStyle = lineColor;
                        ctx.stroke();
                    }

                    // PSYS overlay (system power) — solid translucent line on top of the
                    // battery line so the underlying color shows through where they overlap.
                    if (isPower && hasPsys) {
                        ctx.save();
                        ctx.beginPath();
                        var psysStarted = false;
                        for (i = 0; i < numPoints; i++) {
                            if (psysVals[i] < 0) { psysStarted = false; continue; }
                            x = px(i); y = py(psysVals[i]);
                            if (!psysStarted) { ctx.moveTo(x, y); psysStarted = true; }
                            else ctx.lineTo(x, y);
                        }
                        ctx.strokeStyle = Qt.rgba(
                            Kirigami.Theme.textColor.r,
                            Kirigami.Theme.textColor.g,
                            Kirigami.Theme.textColor.b, 0.65).toString();
                        ctx.lineWidth = 1.5;
                        ctx.stroke();
                        ctx.restore();
                    }

                    // Dot — color reflects current state (charging vs discharging in power mode).
                    if (numPoints > 0) {
                        var dotX = px(numPoints - 1);
                        var dotY = py(values[numPoints - 1]);
                        ctx.beginPath();
                        ctx.arc(dotX, dotY, 6, 0, 2 * Math.PI);
                        ctx.fillStyle = Qt.rgba(cObj.r, cObj.g, cObj.b, 0.25);
                        ctx.fill();
                        ctx.beginPath();
                        ctx.arc(dotX, dotY, 3, 0, 2 * Math.PI);
                        ctx.fillStyle = lineColor;
                        ctx.fill();
                    }
                }
            }
        }

        // Mini legend for the power graph — shown only when PSYS overlay is visible.
        // Disambiguates the solid (battery/state-colored) line from the dashed system line.
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            visible: graph.viewMode === 1 && graph.currentSystemWatts >= 0 && fullRep.showStats

            Item { Layout.fillWidth: true }
            PlasmaComponents.Label {
                text: (graph.isCharging ? "━ " + i18nc("Graph legend", "→ battery") : "━ " + i18nc("Graph legend", "load"))
                font: Kirigami.Theme.smallFont
                color: graph.isCharging ? graph.colorCharging : graph.colorPower
            }
            PlasmaComponents.Label {
                text: "━ " + (graph.activeRaplSource === "package" ? i18nc("Graph legend", "CPU package") : i18nc("Graph legend", "system"))
                font: Kirigami.Theme.smallFont
                color: graph.colorTextBright
                opacity: 0.65
            }
            Item { Layout.fillWidth: true }
        }

        // ── Power Profile Switcher ───────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            visible: graph.ppdAvailable && true && fullRep.showStats
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: i18n("Profile:")
                font: Kirigami.Theme.smallFont
                color: graph.colorText
            }

            Repeater {
                model: graph.availableProfiles
                delegate: PlasmaComponents.ToolButton {
                    Layout.fillWidth: true
                    text: {
                        var label = modelData;
                        if (label === "power-saver") return "🔋 " + i18n("Power Save");
                        if (label === "balanced") return "⚖️ " + i18n("Balanced");
                        if (label === "performance") return "🚀 " + i18n("Performance");
                        return label;
                    }
                    checked: graph.currentProfile === modelData
                    font: Kirigami.Theme.smallFont
                    onClicked: graph.setProfile(modelData)
                }
            }
        }

        // ── TuneD Profile Switcher ─────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            visible: graph.tunedAvailable && fullRep.showStats
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: "TuneD:"
                font: Kirigami.Theme.smallFont
                color: graph.colorText
            }

            PlasmaComponents.ComboBox {
                id: tunedCombo
                Layout.fillWidth: true
                model: graph.tunedDisplayNames
                font: Kirigami.Theme.smallFont

                // Only sync from poll when user isn't mid-switch
                Connections {
                    target: graph
                    function onTunedProfileChanged() {
                        if (!graph.tunedSwitching) {
                            tunedCombo.currentIndex = graph.tunedProfileNames.indexOf(graph.tunedProfile);
                        }
                    }
                }
                onModelChanged: currentIndex = graph.tunedProfileNames.indexOf(graph.tunedProfile)

                onActivated: (index) => {
                    graph.tunedSwitching = true;
                    graph.setTunedProfile(graph.tunedProfileNames[index]);
                }
            }
        }

        // Stats grid — hidden when widget is shrunk
        GridLayout {
            Layout.fillWidth: true
            visible: fullRep.showStats
            columns: 2
            rowSpacing: Kirigami.Units.smallSpacing
            columnSpacing: Kirigami.Units.smallSpacing

            Repeater {
                model: graph.statsModel
                delegate: Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: Kirigami.Units.smallSpacing
                    color: graph.colorCardBg
                    border.color: graph.colorGrid
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents.Label {
                            text: model.label
                            font: Kirigami.Theme.smallFont
                            color: graph.colorText
                        }
                        Item { Layout.fillWidth: true }
                        PlasmaComponents.Label {
                            text: model.value
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.family: "monospace"
                            color: model.accent !== "" ? model.accent : graph.colorTextBright
                        }
                    }
                }
            }
        }

        // Battery health bar
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            visible: graph.batteryHealth > 0 && fullRep.showStats

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Battery Health")
                    font: Kirigami.Theme.smallFont
                    color: graph.colorText
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.Label {
                    text: graph.batteryHealth.toFixed(1) + "%"
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    font.weight: Font.Bold
                    color: graph.batteryHealth > 80 ? graph.colorBattery :
                           graph.batteryHealth > 50 ? graph.colorBatteryMid : graph.colorBatteryLow
                }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 4; radius: 2
                color: graph.colorGrid
                Rectangle {
                    width: parent.width * Math.min(1.0, graph.batteryHealth / 100)
                    height: parent.height; radius: 2
                    color: graph.batteryHealth > 80 ? graph.colorBattery :
                           graph.batteryHealth > 50 ? graph.colorBatteryMid : graph.colorBatteryLow
                }
            }
        }
    }

}
