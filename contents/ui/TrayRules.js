.pragma library

// Which system tray entry each BlackBird HUD control replaces. An entry is replaced while any of its
// controls is on: a tile, or one of the "Show" settings.
//
// Never add these, other parts of Plasma stop working without them:
//   org.kde.plasma.notifications  shows the notification popups
//   org.kde.plasma.clipboard      runs Klipper (the history, also used by BlackBird HUD's Clipboard page)
var rules = [
    { plugin: "org.kde.plasma.networkmanagement", tiles: ["wifi"] },
    { plugin: "org.kde.plasma.bluetooth", tiles: ["bluetooth"] },
    { plugin: "org.kde.plasma.volume", popup: "showSliders" },
    { plugin: "org.kde.plasma.brightness", popup: "showSliders" },
    { plugin: "org.kde.plasma.mediacontroller", popup: "showMedia" },
    { plugin: "org.kde.kdeconnect", tiles: ["kdeconnect"] },
    { plugin: "org.scelles.tailscale", tiles: ["tailscale"] },
    { plugin: "org.kde.plasma.devicenotifier", popup: "showDevices" },
    { plugin: "org.kde.plasma.printmanager", popup: "showPrintQueue" }
];

// tileIds: the shown tiles' ids. popup: a function that returns a "Show" setting's value.
function replaced(tileIds, popup) {
    return rules.filter(function (r) {
        if ((r.tiles || []).some(function (t) { return tileIds.indexOf(t) >= 0; })) {
            return true;
        }
        return r.popup !== undefined && popup(r.popup) === true;
    }).map(function (r) { return r.plugin; });
}
