import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
import "TileSpec.js" as TileSpec
import "TrayRules.js" as TrayRules

// Turns off the system tray entries that BlackBird HUD's own controls replace, and turns them back on
// when the control (or the option) is switched off. It goes through Plasma's scripting
// interface, so the tray updates straight away.
//
// saved.trayState lists the entries already dealt with and the trays BlackBird HUD removed each one
// from. Only those are ever turned back on, and an entry you turn back on yourself in the
// tray's settings is left alone until its BlackBird HUD control changes.
Item {
    id: sync

    required property var saved
    property bool busy: false

    readonly property var wanted: {
        const cfg = Plasmoid.configuration;
        if (!cfg.syncTray) {
            return [];
        }
        const tileIds = Array.from(cfg.tiles).map(t => TileSpec.parse(t).id);
        const kept = Array.from(cfg.trayKeep);
        return TrayRules.replaced(tileIds, key => cfg[key]).filter(p => !kept.includes(p));
    }
    onWantedChanged: delay.restart()
    Component.onCompleted: delay.restart()

    // Settings change one by one, and at login the system tray needs time to load
    Timer {
        id: delay
        interval: 1500
        onTriggered: sync.apply()
    }

    function readState() {
        try {
            const state = JSON.parse(saved.trayState);
            return state && typeof state === "object" && !Array.isArray(state) ? state : {};
        } catch (e) {
            return {};
        }
    }

    function apply() {
        if (busy) {
            delay.restart();
            return;
        }
        const state = readState();
        const target = wanted.slice();
        const remove = target.filter(p => !(p in state));
        const restore = Object.keys(state).filter(p => !target.includes(p));
        if (remove.length === 0 && restore.length === 0) {
            return;
        }
        const restoreIn = {};
        restore.forEach(p => restoreIn[p] = state[p]);

        // Runs inside Plasma. Prints what it did, as JSON.
        // The list must be written as a list. As one comma-separated text, the saved file
        // looks right, but the running tray takes it as a single entry that doesn't exist and
        // unloads all the others, Notifications and Clipboard included.
        const script = "var remove = " + JSON.stringify(remove) + ", restore = " + JSON.stringify(restoreIn) + ";"
            + "var removed = {}, trays = 0;"
            + "panels().concat(desktops()).forEach(function (c) { c.widgets('org.kde.plasma.systemtray').forEach(function (w) {"
            + "  trays++;"
            + "  w.currentConfigGroup = ['General'];"
            + "  var before = String(w.readConfig('extraItems', '')).split(',').filter(function (p) { return p !== ''; });"
            + "  var after = before.filter(function (p) {"
            + "    if (remove.indexOf(p) < 0) { return true; }"
            + "    (removed[p] = removed[p] || []).push(w.id); return false; });"
            + "  Object.keys(restore).forEach(function (p) {"
            + "    if (restore[p].indexOf(w.id) >= 0 && after.indexOf(p) < 0) { after.push(p); } });"
            + "  if (after.join() !== before.join()) { w.writeConfig('extraItems', after); w.reloadConfig(); }"
            + "}); });"
            + "print(JSON.stringify({ trays: trays, removed: removed }));";

        busy = true;
        DBus.SessionBus.asyncCall({
            "service": "org.kde.plasmashell",
            "path": "/PlasmaShell",
            "iface": "org.kde.PlasmaShell",
            "member": "evaluateScript",
            "arguments": [new DBus.string(script)]
        }, reply => {
            sync.busy = false;
            let result;
            try {
                const value = Array.isArray(reply.value) ? reply.value[0] : reply.value;
                result = JSON.parse(String(value));
            } catch (e) {
                console.warn("BlackBird HUD: unexpected reply while updating the system tray:", e);
                return;
            }
            // No tray yet: leave the state alone and try again at the next change
            if (!result.trays) {
                return;
            }
            const next = sync.readState();
            restore.forEach(p => delete next[p]);
            remove.forEach(p => next[p] = result.removed[p] ?? []);
            sync.saved.trayState = JSON.stringify(next);
            sync.saved.sync();
            // Something changed while Plasma was busy
            delay.restart();
        }, error => {
            sync.busy = false;
            console.warn("BlackBird HUD: can't update the system tray:", error?.error?.message ?? error);
        });
    }
}
