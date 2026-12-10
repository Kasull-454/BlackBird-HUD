import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import ".."

// A tile that runs your own shell commands (set up in Configure → Tiles):
//  - ON and OFF commands: a toggle. With a status command (exit code 0 = on) it shows the
//    real state; without one it remembers the state it last set.
//  - Only an ON command: a button that runs it on every click.
// Idea from Kontrol Center by ItsNotMeBro87 (https://github.com/ItsNotMeBro87/plasma6-kontrol-center).
Tile {
    id: tile

    // Which custom tile (see "customTiles" in main.xml); set by the Controls tab
    property string uid

    readonly property var spec: root.customTile(uid)
    readonly property string name: spec?.name ?? ""
    readonly property string onCommand: String(spec?.onCommand ?? "").trim()
    readonly property string offCommand: String(spec?.offCommand ?? "").trim()
    readonly property string statusCommand: String(spec?.statusCommand ?? "").trim()

    readonly property bool configured: onCommand !== "" || offCommand !== ""
    readonly property bool hasStatus: statusCommand !== ""
    // Just an ON command: a button, not a toggle
    readonly property bool isButton: onCommand !== "" && offCommand === "" && !hasStatus
    readonly property bool rememberedOn: Array.from(Plasmoid.configuration.customTilesOn).includes(uid)

    function remember(on) {
        const list = Array.from(Plasmoid.configuration.customTilesOn).filter(u => u !== uid);
        if (on) {
            list.push(uid);
        }
        Plasmoid.configuration.customTilesOn = list;
    }

    // From the status command; -1 until it has answered
    property int reportedState: -1
    property bool running: false

    // A tile deleted in the settings but still listed hides itself
    available: spec !== null
    checked: !isButton && (hasStatus ? reportedState === 1 : rememberedOn)
    iconName: spec?.icon || "system-run-symbolic"
    label: name || i18n("Custom")
    status: {
        if (!configured) {
            return i18n("Not set up");
        }
        if (running) {
            return i18n("Running…");
        }
        if (isButton) {
            return i18nc("A custom tile that runs a command when clicked", "Run");
        }
        return checked ? i18n("On") : i18n("Off");
    }
    hasDetails: true
    detailsTooltip: i18n("Edit this tile")

    onActivated: {
        if (!configured) {
            openSettings();
        } else if (isButton) {
            execute(onCommand);
        } else {
            const turnOn = !checked;
            if (hasStatus) {
                reportedState = turnOn ? 1 : 0;
            } else {
                remember(turnOn);
            }
            execute(turnOn ? onCommand : offCommand);
        }
    }
    onDetailsRequested: openSettings()

    function openSettings() {
        root.open = false;
        Plasmoid.internalAction("configure").trigger();
    }

    // Through sh, so pipes, && and ~ work; the timestamp keeps each run a separate source
    function shell(command) {
        return "sh -c '" + command.replace(/'/g, "'\\''") + "' # " + Date.now();
    }

    function execute(command) {
        if (command === "") {
            refreshStatus();
            return;
        }
        running = true;
        commandRunner.connectSource(shell(command));
    }

    function refreshStatus() {
        if (hasStatus) {
            statusRunner.connectSource(shell(statusCommand));
        }
    }

    // Asks again when the popup opens and every few seconds while it's open, so a state changed
    // elsewhere shows up
    Connections {
        target: root
        function onOpenChanged() {
            if (root.open) {
                tile.refreshStatus();
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.open && tile.hasStatus
        onTriggered: tile.refreshStatus()
    }
    Component.onCompleted: refreshStatus()
    onStatusCommandChanged: {
        reportedState = -1;
        refreshStatus();
    }

    P5Support.DataSource {
        id: commandRunner
        engine: "executable"
        onNewData: source => {
            disconnectSource(source);
            tile.running = false;
            tile.refreshStatus();
        }
    }

    P5Support.DataSource {
        id: statusRunner
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            tile.reportedState = data["exit code"] === 0 ? 1 : 0;
        }
    }
}
