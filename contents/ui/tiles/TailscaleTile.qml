import QtQuick
import ".."

// Connects and disconnects Tailscale; › lists the tailnet's devices. Hidden when Tailscale
// isn't installed.
Tile {
    id: tile

    readonly property var tailscale: root.tailscale

    available: tailscale !== null && tailscale.installed
    toggleEnabled: tailscale !== null && !tailscale.busy
    checked: tailscale?.running ?? false
    iconName: "network-workgroup-symbolic"
    label: "Tailscale"
    status: {
        if (!tailscale) {
            return "";
        }
        if (tailscale.busy) {
            return tailscale.running ? i18n("Disconnecting…") : i18n("Connecting…");
        }
        if (tailscale.running) {
            return i18ncp("Number of Tailscale devices online", "%1 device online", "%1 devices online", tailscale.onlineCount);
        }
        return tailscale.needsLogin ? i18n("Login needed") : i18n("Off");
    }
    hasDetails: true
    detailsTooltip: i18n("Tailnet devices")

    onActivated: {
        if (tailscale.needsLogin) {
            root.pageRequested("tailscale");
        }
        tailscale.toggle();
    }
    onDetailsRequested: root.pageRequested("tailscale")
}
