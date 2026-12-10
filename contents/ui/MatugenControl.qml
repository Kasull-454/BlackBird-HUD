import QtCore
import QtQuick

// KDE Matugen Colors for the Matugen and Dark Mode tiles: whether it's installed, its pause, and
// light or dark. "Off" is its own pause: the service keeps running and stops changing colours
// (pause_mode in its config.conf), also after a restart. Only the tile writes it, when you
// press it.
Item {
    id: control

    property bool installed: false
    // Read from the service's config while the popup is open, as the Style page and the
    // original widget can change it too
    property bool paused: false
    // Light or dark mode, as set in the service's config (read with the pause)
    property bool light: false
    // The service picks light or dark from the colour scheme instead, until a mode is set
    property bool followsScheme: true
    // When a tile last wrote the config: until it's surely on disk, reads keep what was set
    property double lastWrite: 0

    function findService() {
        const name = "kde-matugen-colors";
        const home = StandardPaths.writableLocation(StandardPaths.HomeLocation).toString().replace(/^file:\/\//, "");
        installed = StandardPaths.findExecutable(name).toString() !== ""
            || StandardPaths.findExecutable(name, [home + "/.local/bin"]).toString() !== "";
    }

    // Just the pause; the Style page has the other settings. Created anew at every use, so it
    // reads what is in the file now.
    Component {
        id: pauseComponent
        Settings {
            location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/kde-matugen-colors/config.conf"
            category: "CUSTOM"
            property bool pause_mode: false
            property bool light: false
            property bool plasma_follows_scheme: true
        }
    }

    // Light or dark, with the icons and Plasma style chosen for each on the Style page
    Component {
        id: modeComponent
        Settings {
            location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/kde-matugen-colors/config.conf"
            category: "CUSTOM"
            property bool light: false
            property bool plasma_follows_scheme: true
            property string iconslight
            property string iconsdark
            property string plasma_style_light
            property string plasma_style_dark
        }
    }

    // Switches to light or dark. While running, the service applies its light or dark colour
    // scheme with the icons and Plasma style set for it; while paused it doesn't, so this
    // applies them itself (the last colours it made).
    function setLight(light) {
        if (!installed) {
            return;
        }
        readPause();
        const settings = modeComponent.createObject(control);
        settings.light = light;
        // A fixed choice, or the service would go back to following the colour scheme
        settings.plasma_follows_scheme = false;
        settings.sync();
        control.light = light;
        control.followsScheme = false;
        control.lastWrite = Date.now();
        if (paused) {
            const scheme = StandardPaths.writableLocation(StandardPaths.GenericDataLocation).toString().replace(/^file:\/\//, "")
                + "/color-schemes/KDEMatugen" + (light ? "Light" : "Dark") + ".colors";
            const icons = light ? settings.iconslight : settings.iconsdark;
            const style = light ? settings.plasma_style_light : settings.plasma_style_dark;
            let command = "plasma-apply-colorscheme " + quoted(scheme);
            if (style) {
                command += "; plasma-apply-desktoptheme " + quoted(style);
            }
            if (icons) {
                // plasma-changeicons isn't on PATH; it lives in the libexec directory
                command += "; for d in /usr/libexec /usr/lib/libexec /usr/lib64/libexec /usr/lib/*/libexec; do "
                    + "[ -x \"$d/plasma-changeicons\" ] && exec \"$d/plasma-changeicons\" " + quoted(icons) + "; done";
            }
            root.run("sh -c " + quoted(command));
        }
        settings.destroy();
    }

    function quoted(text) {
        return "'" + String(text).replace(/'/g, "'\\''") + "'";
    }

    function readPause() {
        if (!installed) {
            return;
        }
        if (Date.now() - lastWrite < 3000) {
            return;
        }
        const settings = pauseComponent.createObject(control);
        paused = settings.pause_mode;
        light = settings.light;
        followsScheme = settings.plasma_follows_scheme;
        settings.destroy();
    }

    function setPaused(pause) {
        if (!installed) {
            return;
        }
        const settings = pauseComponent.createObject(control);
        settings.pause_mode = pause;
        settings.sync();
        settings.destroy();
        paused = pause;
        lastWrite = Date.now();
    }

    Component.onCompleted: {
        findService();
        readPause();
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.open
        onTriggered: control.readPause()
    }

    // It may be installed, or removed, while Plasma is running
    Connections {
        target: root
        function onOpenChanged() {
            if (root.open) {
                control.findService();
                control.readPause();
            }
        }
    }
}
