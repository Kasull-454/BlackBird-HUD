import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import "tabs"

// The popup, drawn only with the Plasma style's own pieces:
//   PlasmoidHeading (lock and leave buttons at the very top, then your name + buttons, or Back + page title on a drill-in page)
//   Plasma tab bar: Controls · Notifications · Style · your own tabs
//   body: the current tab or a drill-in page
// Tabs and pages are each loaded on their own, so a broken or missing Plasma component
// only affects that tab or page, never the whole popup.
FocusScope {
    id: panel

    readonly property int pad: Kirigami.Units.gridUnit
    // Header buttons: Default or Large (the old Small, 0, shows as Default)
    readonly property int headerIconSize: Math.round(Kirigami.Units.iconSizes.smallMedium * (Plasmoid.configuration.headerIconSize >= 2 ? 1.6 : 1.3))
    readonly property bool thinHeader: Plasmoid.configuration.headerHeight === 1

    // ---- Tabs ----
    readonly property var tabs: {
        const t = [{ key: "controls", label: i18n("Controls"), icon: "configure-symbolic" }];
        if (notificationsLoader.status === Loader.Ready && notificationsLoader.item?.available) {
            t.push({ key: "notifications", label: i18n("Notifications"), icon: "notifications-symbolic" });
        }
        if (performanceLoader.status === Loader.Ready) {
            t.push({ key: "performance", label: i18n("Performance"), icon: "utilities-system-monitor-symbolic" });
        }
        return t;
    }
    property string currentTab: "controls"
    // Falls back to Controls when the chosen tab is switched off or failed to load
    readonly property string effectiveTab: tabs.some(t => t.key === currentTab) ? currentTab : "controls"
    readonly property int currentTabIndex: Math.max(0, tabs.findIndex(t => t.key === effectiveTab))
    // Three tabs: names always fit (icons only would be for many tabs)
    readonly property bool tabIcons: false
    readonly property int unreadCount: notificationsLoader.item?.unreadCount ?? 0

    function selectTab(key) {
        currentTab = key;
        panel.forceActiveFocus();
    }

    function cycleTab(delta) {
        const n = tabs.length;
        selectTab(tabs[(currentTabIndex + delta + n) % n].key);
    }

    // ---- Drill-in pages ----
    property string page: ""
    // The page in the loader: stays set while a closing page slides out
    property string loadedPage: ""
    readonly property var pageFiles: ({
        "wifi": "pages/WifiPage.qml",
        "bluetooth": "pages/BluetoothPage.qml",
        "audio": "pages/AudioPage.qml",
        "clipboard": "pages/ClipboardPage.qml",
        "colors": "pages/ColorsPage.qml",
        "kdeconnect": "pages/KdeConnectPage.qml",
        "hotspot": "pages/HotspotPage.qml",
        "nightlight": "pages/NightLightPage.qml",
        "vpn": "pages/VpnPage.qml",
        "tailscale": "pages/TailscalePage.qml",
        "style": "pages/StylePage.qml",
        "power": "pages/PowerPage.qml",
        "weather": "pages/WeatherPage.qml"
    })
    // Where a tile's › goes if its page can't load (e.g. an older Plasma)
    readonly property var pageFallbackKcm: ({
        "wifi": "kcm_networkmanagement",
        "bluetooth": "kcm_bluetooth",
        "audio": "kcm_pulseaudio",
        "clipboard": "",
        "colors": "",
        "kdeconnect": "",
        "hotspot": "kcm_networkmanagement",
        "nightlight": "kcm_nightlight",
        "vpn": "kcm_networkmanagement",
        "tailscale": "",
        "style": "",
        "power": "kcm_powerdevilprofilesconfig",
        "weather": ""
    })
    readonly property bool pageOpen: page !== "" && pageLoader.status === Loader.Ready
    readonly property var pageItem: pageOpen ? pageLoader.item : null

    function openPage(name) {
        if (!pageFiles[name]) {
            return;
        }
        page = name;
        loadedPage = name;
        if (pageLoader.status === Loader.Error) {
            page = "";
            loadedPage = "";
            if (pageFallbackKcm[name]) {
                root.openKcm(pageFallbackKcm[name]);
            }
            return;
        }
        pageLoader.forceActiveFocus();
    }

    function closePage() {
        page = "";
        panel.forceActiveFocus();
    }

    Connections {
        target: root
        function onPageRequested(name) {
            panel.openPage(name);
        }
        function onTabRequested(key) {
            panel.selectTab(key);
        }
        function onOpenChanged() {
            if (root.open) {
                panel.fit();
                panel.reset();
            }
        }
    }

    // A page whose hardware went away (e.g. a USB Wi-Fi stick) closes itself
    Connections {
        target: panel.pageItem
        ignoreUnknownSignals: true
        function onAvailableChanged() {
            if (panel.pageItem && !panel.pageItem.available) {
                panel.closePage();
            }
        }
    }

    // 0 = tabs, 1 = page; slides between them. Instant when the popup opens.
    property bool animatePages: false
    property real slide: pageOpen ? 1 : 0
    Behavior on slide {
        enabled: panel.animatePages
        NumberAnimation {
            duration: Kirigami.Units.longDuration
            easing.type: Easing.OutCubic
        }
    }
    onSlideChanged: {
        if (slide === 0 && page === "") {
            loadedPage = "";
        }
    }

    function reset() {
        animatePages = false;
        page = "";
        loadedPage = "";
        Qt.callLater(() => panel.animatePages = true);
        currentTab = "controls";
        panel.forceActiveFocus();
    }

    Component.onCompleted: {
        fit();
        reset();
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            if (panel.pageOpen) {
                panel.closePage();
            } else {
                root.open = false;
            }
            event.accepted = true;
        } else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && (event.modifiers & Qt.ControlModifier) && !panel.pageOpen) {
            panel.cycleTab(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            event.accepted = true;
        }
    }

    // Stays the height of the Controls tab (but never too short for a page), so the popup
    // doesn't jump when switching tabs or opening a page
    // (as in Laetum Control Center; the Style and custom tabs scroll inside it)
    readonly property real bodyHeight: Math.max(controlsLoader.implicitHeight, Kirigami.Units.gridUnit * 16)

    // ---- Popup height ----
    // The popup is as tall as its content, up to the screen; past that the Controls tab
    // scrolls. Plasma applies the minimum and the maximum one at a time, and only tries once.
    // So the maximum is lifted before the height changes, and set again once it has settled:
    // otherwise a growing popup can stay at its old height, with the rest cut off.
    readonly property real wantedHeight: Math.min(column.implicitHeight,
        Screen.height > 0 ? Screen.height - Kirigami.Units.gridUnit * 8 : Infinity)
    property real fitHeight: 0
    property real maxHeight: Infinity

    function fit() {
        maxHeight = Infinity;
        fitHeight = wantedHeight;
        fitTimer.restart();
    }
    onWantedHeightChanged: fit()

    Timer {
        id: fitTimer
        interval: 300
        onTriggered: {
            const window = panel.Window.window;
            if (root.open && window && panel.height < panel.fitHeight - 1) {
                window.height += Math.ceil(panel.fitHeight - panel.height);
            }
            panel.maxHeight = panel.fitHeight;
        }
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: 0

        // ---- Header: the Plasma style's applet heading, reaching the popup's edges ----
        PlasmaExtras.PlasmoidHeading {
            id: heading
            Layout.fillWidth: true
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0

            contentItem: ColumnLayout {
                spacing: 0

                Item {
                    id: header
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    // The same height on the home and page headers, so opening a page doesn't move things
                    readonly property real contentHeight: Math.max(pageHeader.implicitHeight, homeHeader.implicitHeight)
                    // Thin: about half the default, with just enough room around the buttons
                    implicitHeight: panel.thinHeader
                        ? Math.max(Kirigami.Units.gridUnit * 1.5, contentHeight) + Kirigami.Units.smallSpacing * 2
                        : Math.max(Kirigami.Units.gridUnit * 2.5, contentHeight) + Math.round(panel.pad * 1.5)

                    // Home: your picture and name on the left, then (if chosen) the battery, CPU or GPU
                    // ring on the right
                    RowLayout {
                        id: homeHeader
                        readonly property int iconGap: Math.round(panel.headerIconSize * 0.5)
                        // The gap you'd see between two header icons, buttons' padding included
                        readonly property real visibleIconGap: iconGap + Kirigami.Units.smallSpacing * 2
                        anchors.fill: parent
                        anchors.leftMargin: panel.pad
                        anchors.rightMargin: panel.pad
                        spacing: iconGap
                        visible: !panel.pageOpen

                        UserBadge {
                            visible: Plasmoid.configuration.showUser
                            // The picture lines up with the popup's left edge, like the tiles below
                            Layout.leftMargin: -leftPadding
                            avatarSize: Math.round(panel.headerIconSize * (panel.thinHeader ? 1 : 1.3))
                            // A third of the gap between the header's icons
                            gap: Math.max(1, Math.round(homeHeader.visibleIconGap / 3))
                            thin: panel.thinHeader
                        }

                        Loader {
                            id: headerBadge
                            readonly property bool shown: status === Loader.Ready && item.available
                            Layout.fillWidth: true
                            visible: shown
                            // 0 battery, 1 CPU ring, 2 GPU ring, 3 nothing, 4 CPU and GPU as text
                            source: ["BatteryBadge.qml", "CpuBadge.qml", "GpuBadge.qml", "", "UsageTextBadge.qml"][Math.max(0, Math.min(4, Plasmoid.configuration.headerBadge))]
                            onLoaded: {
                                item.thin = Qt.binding(() => panel.thinHeader);
                                // A battery icon as big as the header's buttons
                                item.iconSize = Qt.binding(() => panel.headerIconSize);
                            }
                        }

                        // Without a ring (no battery, or switched off) the name takes the rest
                        Item {
                            Layout.fillWidth: true
                            visible: !headerBadge.shown
                        }

                        // As in the system tray's popup: this widget's settings, and Keep Open
                        RowLayout {
                            spacing: Math.round(homeHeader.iconGap / 2)

                            HeaderButton {
                                readonly property var plasmaAction: Plasmoid.internalAction("configure")
                                visible: plasmaAction !== null && plasmaAction.enabled
                                iconSize: panel.headerIconSize
                                thin: panel.thinHeader
                                iconName: "configure-symbolic"
                                tooltip: plasmaAction ? plasmaAction.text.replace("&", "") : ""
                                onClicked: {
                                    root.pinned = false;
                                    root.open = false;
                                    plasmaAction.trigger();
                                }
                            }
                            HeaderButton {
                                iconSize: panel.headerIconSize
                                thin: panel.thinHeader
                                iconName: "window-pin-symbolic"
                                tooltip: i18n("Keep Open")
                                checkable: true
                                checked: root.pinned
                                onToggled: root.pinned = checked
                            }
                        }
                    }

                    // Page: Back, the page's title and status, and its on/off switch
                    RowLayout {
                        id: pageHeader
                        anchors.fill: parent
                        anchors.leftMargin: panel.pad - Kirigami.Units.smallSpacing
                        anchors.rightMargin: panel.pad
                        spacing: Kirigami.Units.largeSpacing
                        visible: panel.pageOpen

                        HeaderButton {
                            iconSize: panel.headerIconSize
                            thin: panel.thinHeader
                            iconName: Qt.application.layoutDirection === Qt.RightToLeft ? "go-next-symbolic" : "go-previous-symbolic"
                            tooltip: i18n("Back")
                            onClicked: panel.closePage()
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            PC3.Label {
                                id: pageTitle
                                Layout.fillWidth: true
                                text: panel.pageItem ? panel.pageItem.title : ""
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize * (panel.thinHeader ? 1 : 1.25)
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            PC3.Label {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: panel.pageItem ? panel.pageItem.subtitle : ""
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                        }

                        PC3.Switch {
                            visible: panel.pageItem ? panel.pageItem.hasSwitch : false
                            enabled: panel.pageItem ? panel.pageItem.switchEnabled : false
                            checked: panel.pageItem ? panel.pageItem.switchChecked : false
                            Accessible.name: pageTitle.text
                            onToggled: {
                                panel.pageItem.toggleSwitch();
                                // Follow the real state, not the click
                                checked = Qt.binding(() => panel.pageItem ? panel.pageItem.switchChecked : false);
                            }
                        }
                    }
                }
            }
        }

        // ---- Tabs: the Plasma style's tab bar ----
        PC3.TabBar {
            id: tabBar
            Layout.fillWidth: true
            Layout.leftMargin: panel.pad
            Layout.rightMargin: panel.pad
            Layout.topMargin: Kirigami.Units.smallSpacing
            visible: !panel.pageOpen && panel.tabs.length > 1
            // Follow the panel's state rather than keeping the clicked index
            onCurrentIndexChanged: {
                if (currentIndex >= 0 && currentIndex < panel.tabs.length && panel.tabs[currentIndex].key !== panel.effectiveTab) {
                    panel.selectTab(panel.tabs[currentIndex].key);
                }
            }

            Repeater {
                model: panel.tabs

                delegate: PC3.TabButton {
                    id: tabItem
                    required property int index
                    required property var modelData
                    readonly property int badge: modelData.key === "notifications" ? panel.unreadCount : 0

                    // The unread count, as Plasma's own applets show counts
                    text: badge > 0
                        ? i18nc("Tab name and its number of unread notifications", "%1 (%2)", modelData.label, badge > 99 ? "99+" : badge)
                        : modelData.label
                    icon.name: panel.tabIcons ? modelData.icon : ""
                    display: panel.tabIcons ? PC3.AbstractButton.IconOnly : PC3.AbstractButton.TextOnly
                    Kirigami.MnemonicData.enabled: false
                    onClicked: panel.selectTab(modelData.key)

                    PC3.ToolTip.text: text
                    PC3.ToolTip.visible: hovered && panel.tabIcons
                    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }

        Binding {
            target: tabBar
            property: "currentIndex"
            value: panel.currentTabIndex
        }

        // ---- Body ----
        // The tabs slide a little to the left and fade as a page slides in from the right
        Item {
            id: body
            Layout.fillWidth: true
            // Takes what's left when the window can't be as tall as the content
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            // On a page the tab bar is hidden: the body takes its room, so the popup keeps the
            // same height as on the tabs
            Layout.preferredHeight: panel.bodyHeight + (panel.pageOpen && panel.tabs.length > 1
                ? tabBar.implicitHeight + Kirigami.Units.smallSpacing + Kirigami.Units.largeSpacing - panel.pad : 0)
            Layout.leftMargin: panel.pad
            Layout.rightMargin: panel.pad
            Layout.topMargin: tabBar.visible ? Kirigami.Units.largeSpacing : panel.pad
            clip: panel.slide > 0 && panel.slide < 1

            readonly property real travel: width * 0.3

            StackLayout {
                id: tabStack
                width: body.width
                height: body.height
                x: -panel.slide * body.travel
                opacity: 1 - panel.slide
                visible: panel.slide < 1 || !panel.pageOpen
                // In the order below; the custom tabs come last
                currentIndex: Math.max(0, ["controls", "notifications", "performance"].indexOf(panel.effectiveTab))

                Loader {
                    id: controlsLoader
                    source: "tabs/ControlsTab.qml"
                }
                Loader {
                    id: notificationsLoader
                    active: Plasmoid.configuration.showNotificationsTab
                    source: "tabs/NotificationsTab.qml"
                }
                Loader {
                    id: performanceLoader
                    // KStats, as a whole
                    source: "tabs/PerformanceTab.qml"
                }
            }

            Loader {
                id: pageLoader
                width: body.width
                height: body.height
                x: (1 - panel.slide) * body.travel
                opacity: panel.slide
                // Visible from the start of the slide, so the page can take keyboard focus
                visible: panel.slide > 0 || panel.pageOpen
                source: panel.loadedPage !== "" ? (panel.pageFiles[panel.loadedPage] ?? "") : ""
            }
        }

        // Tell KStats when it's on screen, so its sensors only run then
        Binding {
            target: performanceLoader.item
            property: "current"
            value: root.open && !panel.pageOpen && panel.effectiveTab === "performance"
            when: performanceLoader.status === Loader.Ready
        }

        // Tell the Notifications tab when it's on screen, to mark notifications read
        Binding {
            target: notificationsLoader.item
            property: "current"
            value: root.open && !panel.pageOpen && panel.effectiveTab === "notifications"
            when: notificationsLoader.status === Loader.Ready
        }

        Item {
            Layout.preferredHeight: panel.pad
        }
    }
}
