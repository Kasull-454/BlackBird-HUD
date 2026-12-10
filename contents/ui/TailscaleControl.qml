import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

// Tailscale through its command line, shared by the Tailscale tile and page.
// Based on the Tailscale widget (org.scelles.tailscale) by Sébastien Celles, MIT license:
// see LICENSE.tailscale.
Item {
    id: control

    // The tailscale program is there (also true in the demo)
    property bool installed: false
    // Tailscale's own state: "Running", "Stopped", "NeedsLogin", "Starting", …
    property string backendState: "Unknown"
    readonly property bool running: backendState === "Running"
    readonly property bool needsLogin: backendState === "NeedsLogin"
    property string ip: ""
    property string hostname: ""
    property string os: ""
    // Where to log in, while Tailscale asks for it
    property string authUrl: ""
    // { name, ip, os, online }, sorted by name
    property var peers: []
    readonly property int onlineCount: peers.filter(p => p.online).length
    property string lastError: ""
    // Connecting or disconnecting
    property bool busy: false

    readonly property bool demo: Plasmoid.configuration.tailscaleDemo
    property bool demoRunning: true

    // ---- Status ----
    property bool checking: false

    function refresh() {
        if (demo) {
            installed = true;
            lastError = "";
            parseStatus(demoRunning ? demoStatus : { BackendState: "Stopped" });
            return;
        }
        if (checking) {
            return;
        }
        checking = true;
        statusSource.connectSource("LC_ALL=C timeout 10 tailscale status --json # " + Date.now());
    }

    // Phones often call themselves "localhost": use the name they have in the tailnet
    function deviceName(device) {
        const host = device.HostName || "";
        return host !== "" && host !== "localhost" ? host : ((device.DNSName || "").split(".")[0] || host);
    }

    function parseStatus(s) {
        backendState = s.BackendState || "Unknown";
        const self = s.Self ?? {};
        ip = (self.TailscaleIPs ?? [])[0] ?? "";
        hostname = deviceName(self);
        os = self.OS ?? "";
        // It gets opened in the browser, so only a web address will do
        authUrl = /^https:\/\//.test(s.AuthURL ?? "") ? s.AuthURL : "";
        // While disconnected Tailscale still lists the devices it last knew about
        const list = running ? Object.values(s.Peer ?? {}).map(p => ({
            name: deviceName(p),
            ip: (p.TailscaleIPs ?? [])[0] ?? "",
            os: p.OS ?? "",
            online: p.Online === true
        })) : [];
        list.sort((a, b) => a.name.localeCompare(b.name) || a.ip.localeCompare(b.ip));
        // Only when something changed, so the list on screen isn't rebuilt at every check
        if (JSON.stringify(list) !== JSON.stringify(peers)) {
            peers = list;
        }
    }

    P5Support.DataSource {
        id: statusSource
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            control.checking = false;
            if (control.demo) {
                return;
            }
            const code = data["exit code"];
            control.installed = code !== 127;
            try {
                if (code !== 0) {
                    throw (data.stderr || "").trim() || i18n("Tailscale isn't responding");
                }
                control.parseStatus(JSON.parse(data.stdout));
                control.lastError = control.actionError;
            } catch (e) {
                control.parseStatus({ BackendState: "Unknown" });
                control.lastError = String(e);
            }
        }
    }

    // ---- Connect and disconnect ----
    // Kept on screen until the next attempt or until Tailscale's state changes; a status check
    // alone doesn't clear it
    property string actionError: ""
    onBackendStateChanged: actionError = ""

    function toggle() {
        if (busy) {
            return;
        }
        if (demo) {
            demoRunning = !demoRunning;
            refresh();
            return;
        }
        // Without the timeout "up" waits forever for a login
        const command = running ? "tailscale down" : "tailscale up --timeout=60s";
        actionError = "";
        lastError = "";
        busy = true;
        // First as the user, which is enough for Tailscale's operator (tailscale set --operator).
        // Only if Tailscale refuses that, again as root, after Plasma asks for the password.
        actionSource.connectSource("sh -c 'out=$(LC_ALL=C " + command + " 2>&1) && exit 0; "
            + "case \"$out\" in *\"ccess denied\"*|*\"sudo tailscale\"*) exec pkexec " + command + ";; esac; "
            + "printf %s \"$out\" >&2; exit 1' # " + Date.now());
    }

    P5Support.DataSource {
        id: actionSource
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            control.busy = false;
            const code = data["exit code"];
            // 126: the password window was closed. A login is asked for on the page instead.
            if (code !== 0 && code !== 126 && !control.needsLogin) {
                control.actionError = (data.stderr || "").trim() || i18n("Tailscale couldn't change the connection");
            }
            control.refresh();
        }
    }

    // Only while BlackBird HUD is open. Faster while connecting, to show the login or the result.
    Timer {
        interval: control.busy ? 1500 : Math.max(1, Plasmoid.configuration.tailscaleInterval) * 1000
        repeat: true
        triggeredOnStart: true
        running: root.open
        onTriggered: control.refresh()
    }
    onDemoChanged: {
        actionError = "";
        refresh();
    }
    // So the tile is already there at the first opening
    Component.onCompleted: refresh()

    // ---- Demo ----
    // Made-up devices (NATO names, addresses from Tailscale's range), for screenshots or for
    // trying the page without Tailscale
    readonly property var demoStatus: ({
        BackendState: "Running",
        Self: { HostName: "demo-host", TailscaleIPs: ["100.64.99.1"], OS: "linux" },
        Peer: {
            "alpha": { HostName: "alpha", TailscaleIPs: ["100.64.99.10"], OS: "linux", Online: true },
            "bravo": { HostName: "bravo", TailscaleIPs: ["100.64.99.11"], OS: "linux", Online: true },
            "charlie": { HostName: "charlie", TailscaleIPs: ["100.64.99.12"], OS: "macOS", Online: true },
            "delta": { HostName: "delta", TailscaleIPs: ["100.64.99.13"], OS: "windows", Online: false },
            "echo": { HostName: "localhost", DNSName: "echo.example.ts.net.", TailscaleIPs: ["100.64.99.14"], OS: "android", Online: true },
            "foxtrot": { HostName: "foxtrot", TailscaleIPs: ["100.64.99.15"], OS: "iOS", Online: true },
            "golf": { HostName: "golf", TailscaleIPs: ["100.64.99.16"], OS: "linux", Online: false }
        }
    })
}
