import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.workspace.dbus as DBus
import ".."

// Notification history, from the same shared model the Notifications applet uses:
// closing or reading a notification here does the same over there
ColumnLayout {
    id: notificationsTab

    // Set by the panel while this tab is showing
    property bool current: false

    // For the badge on the tab
    readonly property int unreadCount: unread.count
    readonly property bool available: NotificationManager.Server.valid

    // Ticks once a minute so "5 min ago" stays right
    property date now: new Date()

    spacing: Kirigami.Units.largeSpacing

    onCurrentChanged: {
        if (current) {
            now = new Date();
            markAllRead();
        }
    }

    // ClearExpired only removes notifications that timed out. The rest (a popup still on
    // screen, resident or dismissed ones, finished jobs) are closed one by one, from the end.
    // Closing the last child of a group also removes the group's row above it, so the next
    // row to look at is the one below that point at most. Running jobs are left alone.
    function clearAll() {
        history.clear(NotificationManager.Notifications.ClearExpired);
        let i = history.count - 1;
        while (i >= 0) {
            const idx = history.index(i, 0);
            const running = history.data(idx, NotificationManager.Notifications.TypeRole) === NotificationManager.Notifications.JobType
                && history.data(idx, NotificationManager.Notifications.JobStateRole) !== NotificationManager.Notifications.JobStateStopped;
            if (!running) {
                history.close(idx);
            }
            i = Math.min(i - 1, history.count - 1);
        }
    }

    function markAllRead() {
        for (let i = 0; i < history.count; ++i) {
            history.setData(history.index(i, 0), true, NotificationManager.Notifications.ReadRole);
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: notificationsTab.current && root.open
        onTriggered: notificationsTab.now = new Date()
    }

    // New notifications that arrive while the tab is open count as read
    Connections {
        target: history
        function onCountChanged() {
            if (notificationsTab.current && root.open) {
                Qt.callLater(notificationsTab.markAllRead);
            }
        }
    }

    NotificationManager.Settings {
        id: settings
    }

    UnreadCounter {
        id: unread
        model: history
    }

    NotificationManager.Notifications {
        id: history
        showExpired: true
        showDismissed: true
        // File copies and downloads, with their progress
        showJobs: true
        sortMode: NotificationManager.Notifications.SortByDate
        // Grouped by app; a group shows its newest two until it's expanded, and anything unread
        groupMode: NotificationManager.Notifications.GroupApplicationsFlat
        groupLimit: 2
        expandUnread: true
        ignoreBlacklistDuringInhibition: true
        blacklistedDesktopEntries: settings.historyBlacklistedApplications
        blacklistedNotifyRcNames: settings.historyBlacklistedServices
        urgencies: {
            let urgencies = NotificationManager.Notifications.CriticalUrgency | NotificationManager.Notifications.NormalUrgency;
            if (settings.lowPriorityHistory) {
                urgencies |= NotificationManager.Notifications.LowUrgency;
            }
            return urgencies;
        }
    }

    // ---- Do Not Disturb and Clear all ----
    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PC3.Switch {
            id: dndSwitch
            text: i18n("Do Not Disturb")
            checked: NotificationManager.Server.inhibited
            // Same as the Do Not Disturb tile: let the Notifications applet do it
            onToggled: {
                checked = Qt.binding(() => NotificationManager.Server.inhibited);
                DBus.SessionBus.asyncCall({
                    "service": "org.kde.kglobalaccel",
                    "path": "/component/plasmashell",
                    "iface": "org.kde.kglobalaccel.Component",
                    "member": "invokeShortcut",
                    "arguments": [new DBus.string("toggle do not disturb")]
                });
            }
        }

        Item {
            Layout.fillWidth: true
        }

        PC3.ToolButton {
            icon.name: "edit-clear-history-symbolic"
            text: i18n("Clear all")
            enabled: history.count > 0
            onClicked: notificationsTab.clearAll()
        }
    }

    // ---- The list ----
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: Kirigami.Units.smallSpacing * 2
        boundsBehavior: Flickable.StopAtBounds
        model: history

        PC3.ScrollBar.vertical: PC3.ScrollBar {
            id: vbar
        }

        Kirigami.WheelHandler {
            target: list
            filterMouseEvents: true
        }

        PlasmaExtras.PlaceholderMessage {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4
            visible: list.count === 0
            iconName: "notifications-symbolic"
            text: i18n("No notifications")
        }

        // A group's header row (the app, how many, show more / fewer), or a notification or job.
        // A group's notifications are indented under its header.
        delegate: Loader {
            id: row

            required property var model
            required property int index
            readonly property bool isGroup: model.isGroup ?? false
            readonly property bool inGroup: model.isInGroup ?? false

            width: list.width - (vbar.size < 1 ? vbar.width + Kirigami.Units.smallSpacing : 0)
            sourceComponent: isGroup ? groupHeader : notificationCard

            Component {
                id: notificationCard

                Item {
                    implicitHeight: card.implicitHeight

                    NotificationCard {
                        id: card
                        x: row.inGroup ? Kirigami.Units.largeSpacing * 2 : 0
                        width: parent.width - x
                        model: row.model
                        now: notificationsTab.now
                        onCloseRequested: history.close(history.index(row.index, 0))
                        onDefaultActionRequested: {
                            history.invokeDefaultAction(history.index(row.index, 0), resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
                            root.open = false;
                        }
                        onActionRequested: actionName => {
                            history.invokeAction(history.index(row.index, 0), actionName, resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
                        }
                        onConfigureRequested: {
                            history.configure(history.index(row.index, 0));
                            root.open = false;
                        }
                        onSuspendRequested: history.suspendJob(history.index(row.index, 0))
                        onResumeRequested: history.resumeJob(history.index(row.index, 0))
                        onKillRequested: history.killJob(history.index(row.index, 0))
                    }
                }
            }

            Component {
                id: groupHeader

                RowLayout {
                    readonly property int total: row.model.groupChildrenCount ?? 0
                    readonly property int shown: row.model.expandedGroupChildrenCount ?? 0
                    readonly property bool expanded: row.model.isGroupExpanded ?? false

                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        Layout.leftMargin: Kirigami.Units.smallSpacing
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        source: row.model.applicationIconName ?? ""
                        visible: source !== ""
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        text: i18ncp("App name and how many notifications it has", "%2 · %1 notification", "%2 · %1 notifications",
                                     parent.total, row.model.applicationName ?? "")
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                    PC3.ToolButton {
                        visible: parent.expanded || parent.total > parent.shown
                        text: parent.expanded ? i18n("Show fewer") : i18np("Show %1 more", "Show %1 more", parent.total - parent.shown)
                        onClicked: history.setData(history.index(row.index, 0), !parent.expanded, NotificationManager.Notifications.IsGroupExpandedRole)
                    }
                    PC3.ToolButton {
                        icon.name: "window-close-symbolic"
                        icon.width: Kirigami.Units.iconSizes.small
                        icon.height: Kirigami.Units.iconSizes.small
                        display: PC3.AbstractButton.IconOnly
                        text: i18n("Close all from %1", row.model.applicationName ?? "")
                        onClicked: history.close(history.index(row.index, 0))
                        PC3.ToolTip.text: text
                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                }
            }
        }
    }
}
