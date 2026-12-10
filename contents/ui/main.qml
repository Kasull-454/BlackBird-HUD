import QtCore
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.workspace.dbus as DBus
import "TileSpec.js" as TileSpec

// A container inside the panel, like the system tray ("CustomEmbedded" in metadata.json). This
// comes from SiC Control Center, where it holds the Plasma widgets of the custom tabs; here it
// holds none, but stays so the popup works as there.
// For containers Plasma has no compact and full representation: the panel shows what's in
// here, and the popup (Popup.qml) is opened with "open".
ContainmentItem {
    id: root

    Plasmoid.icon: Plasmoid.configuration.icon

    Layout.minimumWidth: compact.Layout.minimumWidth
    Layout.maximumWidth: compact.Layout.maximumWidth
    Layout.minimumHeight: compact.Layout.minimumHeight
    Layout.maximumHeight: compact.Layout.maximumHeight

    // ---- In the panel ----
    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: Plasmoid.title
        subText: i18n("Quick settings, volume, brightness and media")
        location: Plasmoid.location
        active: !root.open

        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: Plasmoid.title
        Accessible.onPressAction: root.open = !root.open
        Keys.onPressed: event => {
            if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].includes(event.key)) {
                root.open = !root.open;
                event.accepted = true;
            }
        }

        CompactRepresentation {
            id: compact
            anchors.fill: parent
        }
    }

    // Everything is drawn with the Plasma style: the accent is the style's own highlight colour
    readonly property color accentColor: Kirigami.Theme.highlightColor

    // Custom tiles, set up on the Tiles settings page
    readonly property var customTiles: {
        try {
            const list = JSON.parse(Plasmoid.configuration.customTiles || "[]");
            return Array.isArray(list) ? list : [];
        } catch (e) {
            return [];
        }
    }

    // Every tile is this tall, whatever its width. Same as Laetum Control Center.
    readonly property real tileHeight: Kirigami.Units.gridUnit * 4.8
    // One and a half times Plasma's small-medium icons, and the › arrows one and a half
    // times the small ones
    readonly property int tileIconSize: Math.round(Kirigami.Units.iconSizes.smallMedium * 1.5)
    readonly property int tileArrowSize: Math.round(Kirigami.Units.iconSizes.small * 1.5)

    function customTile(uid) {
        return customTiles.find(t => t.uid === uid) ?? null;
    }

    // ---- Popup ----
    // Whether the popup is open
    property bool open: false
    // Keep Open, from the header: clicking elsewhere doesn't close the popup
    property bool pinned: false

    Loader {
        source: "Popup.qml"
    }

    // The widget's keyboard shortcut
    Connections {
        target: Plasmoid
        function onActivated() {
            root.open = !root.open;
        }
    }

    // Menus open from the popup, so it does not close under them
    property int openMenus: 0
    function menuStatusChanged(status) {
        if (status === PlasmaExtras.Menu.Open) {
            openMenus++;
        } else if (status === PlasmaExtras.Menu.Closed) {
            openMenus = Math.max(0, openMenus - 1);
        }
    }

    // Colour and file windows open from BlackBird HUD, so it doesn't close under them
    property int openDialogs: 0
    function dialogOpened(opened) {
        openDialogs = Math.max(0, openDialogs + (opened ? 1 : -1));
    }

    // Sections ask the panel to show one of its tabs
    signal tabRequested(string tab)

    // ---- What BlackBird HUD remembers by itself ----
    readonly property SavedState saved: SavedState {
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/blackbird-hudrc"
        category: "Widget-" + Plasmoid.id
    }

    // BlackBird HUD was a container from the start, so its settings are already in place
    readonly property bool settingsReady: true

    Loader {
        active: root.settingsReady
        Component.onCompleted: setSource("TraySync.qml", { saved: root.saved })
    }

    // Tailscale, shared by its tile and page. Only runs while the tile is shown.
    readonly property var tailscale: tailscaleLoader.status === Loader.Ready ? tailscaleLoader.item : null
    Loader {
        id: tailscaleLoader
        active: Array.from(Plasmoid.configuration.tiles).some(t => TileSpec.parse(t).id === "tailscale")
        source: "TailscaleControl.qml"
    }

    // Battery & Power Graph, for the Power Mode tile's page. Polls while that tile is shown, so
    // the graph has its history when the page opens.
    readonly property var powerGraph: powerGraphLoader.status === Loader.Ready ? powerGraphLoader.item : null
    Loader {
        id: powerGraphLoader
        active: Array.from(Plasmoid.configuration.tiles).some(t => TileSpec.parse(t).id === "powerprofile")
        source: "powergraph/PowerGraphData.qml"
        // Every 2 seconds instead of every second, as it runs all the time
        onLoaded: item.refreshInterval = 2
    }

    // Modern Weather (weather/WeatherControl.qml), for the banner above the tiles and its page
    readonly property var weather: weatherLoader.status === Loader.Ready ? weatherLoader.item : null
    Loader {
        id: weatherLoader
        active: Plasmoid.configuration.showWeather
        source: "weather/WeatherControl.qml"
    }

    // This widget's settings, from inside the popup
    function openSettings() {
        const action = Plasmoid.internalAction("configure");
        if (action) {
            root.pinned = false;
            root.open = false;
            action.trigger();
        }
    }

    // KDE Matugen Colors, for the Matugen tile and the Style page
    readonly property var matugen: matugenLoader.status === Loader.Ready ? matugenLoader.item : null
    Loader {
        id: matugenLoader
        active: root.settingsReady
        source: "MatugenControl.qml"
    }

    // ---- Helpers used by the tiles and rows ----
    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    function run(command) {
        // The executable engine ignores a source that is still connected, so make each run unique
        executable.connectSource(command + " # " + Date.now());
    }

    // Launch by desktop file ID if one exists, otherwise as a command
    function runApp(id) {
        const quoted = "'" + String(id).replace(/'/g, "'\\''") + "'";
        run("sh -c 'for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $(echo \"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" | tr : \" \"); do "
            + "[ -e \"$d/applications/$0.desktop\" ] && exec kstart --application \"$0\"; done; exec kstart -- \"$0\"' " + quoted);
        root.open = false;
    }

    function openKcm(name) {
        KCMUtils.KCMLauncher.openSystemSettings(name);
        root.open = false;
    }

    // Tiles ask the popup to slide in one of the pages in pages/ ("wifi", "bluetooth", "audio", ...)
    signal pageRequested(string page)

    // Night Light, shared by its tile and page. Loaded on its own, so a missing Plasma
    // component only hides the Night Light tile.
    readonly property var nightLight: nightLightLoader.status === Loader.Ready ? nightLightLoader.item : null
    Loader {
        id: nightLightLoader
        source: "NightLightControl.qml"
    }

    // Through Klipper, so it works with the popup closed and lands in the clipboard history.
    // Without Klipper (the tray's Clipboard entry turned off) through Qt's clipboard instead.
    function copyText(text) {
        if (!klipper.registered) {
            copyHelper.text = text;
            copyHelper.selectAll();
            copyHelper.copy();
            return;
        }
        // No "signature" key in D-Bus calls: Plasma 6.7 then sends the call without its
        // arguments and it fails. The typed values (DBus.string, DBus.uint32) set the types.
        DBus.SessionBus.asyncCall({
            "service": "org.kde.klipper",
            "path": "/klipper",
            "iface": "org.kde.klipper.klipper",
            "member": "setClipboardContents",
            "arguments": [new DBus.string(text)]
        });
    }

    DBus.DBusServiceWatcher {
        id: klipper
        busType: DBus.BusType.Session
        watchedService: "org.kde.klipper"
    }

    TextEdit {
        id: copyHelper
        visible: false
    }

    // ---- Colour picker ----
    readonly property int colorHistoryLength: 12

    function rememberColor(hex) {
        const history = Array.from(Plasmoid.configuration.colorHistory).filter(c => c !== hex);
        history.unshift(hex);
        Plasmoid.configuration.colorHistory = history.slice(0, colorHistoryLength);
    }

    // KWin's picker (the one the Color Picker applet uses): crosshair, click, ARGB back.
    // The popup closes first so it isn't in the way.
    function pickColor() {
        root.open = false;
        pickDelay.start();
    }

    Timer {
        id: pickDelay
        interval: Kirigami.Units.longDuration * 2
        onTriggered: DBus.SessionBus.asyncCall({
            "service": "org.kde.KWin",
            "path": "/ColorPicker",
            "iface": "org.kde.kwin.ColorPicker",
            "member": "pick"
        }, (reply) => {
            let argb = reply.value;
            if (Array.isArray(argb)) {
                argb = argb[0];
            }
            argb = Number(argb);
            if (isNaN(argb)) {
                return;
            }
            const hex = "#" + (argb & 0xffffff).toString(16).padStart(6, "0").toUpperCase();
            root.rememberColor(hex);
            root.copyText(hex);
        }, () => {
            // Escape cancels the pick with an error reply
        })
    }
}
