import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import ".."

// The tailnet's devices: this computer, the ones online, then the others. A click copies a
// device's address. The header's switch connects and disconnects.
ColumnLayout {
    id: page

    readonly property var tailscale: root.tailscale

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: "Tailscale"
    readonly property string subtitle: {
        if (!tailscale) {
            return "";
        }
        if (tailscale.busy) {
            return tailscale.running ? i18n("Disconnecting…") : i18n("Connecting…");
        }
        if (tailscale.running) {
            return i18nc("This computer's name and Tailscale address", "%1 · %2", tailscale.hostname, tailscale.ip);
        }
        return tailscale.needsLogin ? i18n("Login needed") : i18n("Disconnected");
    }
    readonly property bool hasSwitch: true
    readonly property bool switchChecked: tailscale?.running ?? false
    readonly property bool switchEnabled: tailscale !== null && !tailscale.busy
    readonly property bool available: tailscale !== null && tailscale.installed
    function toggleSwitch() {
        tailscale.toggle();
    }

    readonly property string filter: search.text.trim().toLowerCase()
    readonly property var matching: (tailscale?.peers ?? []).filter(p => filter === ""
        || p.name.toLowerCase().includes(filter) || p.ip.includes(filter) || p.os.toLowerCase().includes(filter))
    readonly property var online: matching.filter(p => p.online)
    readonly property var offline: Plasmoid.configuration.tailscaleOffline ? matching.filter(p => !p.online) : []
    readonly property bool hasDevices: (tailscale?.running ?? false) && tailscale.peers.length > 0

    // The address just copied, to say so on its row
    property string copiedIp: ""

    function copy(ip) {
        root.copyText(ip);
        copiedIp = ip;
        copiedTimer.restart();
    }

    Timer {
        id: copiedTimer
        interval: 1500
        onTriggered: page.copiedIp = ""
    }

    spacing: Kirigami.Units.largeSpacing

    component SectionLabel: PC3.Label {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.largeSpacing
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.bottomMargin: Kirigami.Units.smallSpacing
        font: Kirigami.Theme.smallFont
        opacity: 0.7
    }

    component DeviceRow: ListRow {
        id: deviceRow

        property var device
        readonly property bool copied: page.copiedIp !== "" && page.copiedIp === device.ip

        Layout.fillWidth: true
        enabled: device.ip !== ""
        iconName: /^(android|ios)$/i.test(device.os) ? "smartphone-symbolic" : "computer-symbolic"
        title: device.name
        subtitle: copied ? i18n("Address copied") : device.ip
        Accessible.description: i18nc("Tailscale device: state, address", "%1, %2", device.online ? i18n("Online") : i18n("Offline"), device.ip)
        onClicked: page.copy(device.ip)

        PC3.ToolTip.text: i18n("Copy the address")
        PC3.ToolTip.visible: hovered && !copied
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

        PC3.Label {
            visible: text !== ""
            text: deviceRow.device.os
            textFormat: Text.PlainText
            font: Kirigami.Theme.smallFont
            opacity: 0.6
        }
        Rectangle {
            Layout.preferredWidth: Math.round(Kirigami.Units.smallSpacing * 1.5)
            Layout.preferredHeight: Layout.preferredWidth
            radius: width / 2
            color: deviceRow.device.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.disabledTextColor
        }
    }

    PC3.TextField {
        id: search
        Layout.fillWidth: true
        visible: page.hasDevices
        placeholderText: i18n("Search devices…")
        // Escape clears the search first, then goes back
        Keys.onEscapePressed: event => {
            if (text !== "") {
                text = "";
            } else {
                event.accepted = false;
            }
        }
    }

    // What went wrong, also while the devices are shown
    PC3.Label {
        Layout.fillWidth: true
        Layout.preferredWidth: 0
        visible: text !== "" && page.hasDevices
        text: page.tailscale?.lastError ?? ""
        textFormat: Text.PlainText
        color: Kirigami.Theme.negativeTextColor
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
    }

    PC3.ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: page.hasDevices

        contentWidth: availableWidth
        PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

        ColumnLayout {
            width: scroll.availableWidth
            spacing: 2

            SectionLabel {
                Layout.topMargin: 0
                visible: page.filter === ""
                text: i18n("This device")
            }
            DeviceRow {
                visible: page.filter === ""
                device: ({
                    name: page.tailscale?.hostname ?? "",
                    ip: page.tailscale?.ip ?? "",
                    os: page.tailscale?.os ?? "",
                    online: true
                })
            }

            SectionLabel {
                visible: page.online.length > 0
                text: i18nc("Number of Tailscale devices", "Online (%1)", page.online.length)
            }
            Repeater {
                model: page.online
                delegate: DeviceRow {
                    required property var modelData
                    device: modelData
                }
            }

            SectionLabel {
                visible: page.offline.length > 0
                text: i18nc("Number of Tailscale devices", "Offline (%1)", page.offline.length)
            }
            Repeater {
                model: page.offline
                delegate: DeviceRow {
                    required property var modelData
                    device: modelData
                }
            }

            SectionLabel {
                visible: page.online.length === 0 && page.offline.length === 0
                text: page.filter !== "" ? i18n("No devices found") : i18n("No other devices are online")
            }
        }
    }

    // Disconnected, logged out, alone in the tailnet, or an error
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !page.hasDevices

        PlasmaExtras.PlaceholderMessage {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4
            iconName: "network-workgroup-symbolic"
            text: {
                if (page.tailscale?.running) {
                    return i18n("No other devices in the tailnet");
                }
                return page.tailscale?.needsLogin ? i18n("Log in to Tailscale") : i18n("Tailscale is disconnected");
            }
            explanation: {
                if (page.tailscale?.lastError) {
                    return page.tailscale.lastError;
                }
                if (page.tailscale?.running) {
                    return "";
                }
                return page.tailscale?.needsLogin
                    ? i18n("Tailscale needs you to log in, in the browser.")
                    : i18n("Connect to see the tailnet's devices.");
            }
            helpfulAction: page.tailscale?.needsLogin ? loginAction : null
        }

        Kirigami.Action {
            id: loginAction
            // Tailscale only gives the login page's address after it's asked to connect
            readonly property string url: page.tailscale?.authUrl ?? ""
            enabled: url !== "" || !page.tailscale?.busy
            icon.name: "internet-web-browser-symbolic"
            text: url !== "" ? i18n("Open the login page") : (page.tailscale?.busy ? i18n("Connecting…") : i18n("Log in"))
            onTriggered: {
                if (url !== "") {
                    Qt.openUrlExternally(url);
                    root.open = false;
                } else {
                    page.tailscale.toggle();
                }
            }
        }
    }
}
