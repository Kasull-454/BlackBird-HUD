import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// Panel button: network, volume and battery indicators side by side, like the system tray.
// Each indicator lives in its own file so a missing Plasma component only hides that icon.
MouseArea {
    id: compact

    property bool wasExpanded: false
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int iconSize: {
        const thickness = vertical ? width : height;
        // Same default as the system tray: small-medium icons, smaller only on thin panels
        return Math.min(Kirigami.Units.iconSizes.smallMedium, Kirigami.Units.iconSizes.roundedIconSize(thickness));
    }
    readonly property bool anyIndicator: media.shown || network.shown || volume.shown || battery.shown || notifications.shown

    Layout.minimumWidth: vertical ? -1 : layout.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.maximumWidth: vertical ? -1 : Layout.minimumWidth
    Layout.minimumHeight: vertical ? layout.implicitHeight + Kirigami.Units.smallSpacing * 2 : -1
    Layout.maximumHeight: vertical ? Layout.minimumHeight : -1

    hoverEnabled: true
    // Right click: the same menu Plasma shows for any widget in a panel, built from Plasma's
    // own actions (they come translated and do exactly what Plasma's menu does):
    // this widget's Configure…, then the panel's Add or Manage Widgets…, the panel's extra
    // actions and Show Panel Configuration.
    // (ContainmentItem.openContextMenu() can't be used: it looks for the widget at the
    // panel's top-left corner, not under the mouse.)
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    readonly property var panelContainment: Plasmoid.containment

    function enabledAction(action) {
        return action && action.enabled && action.visible !== false ? action : null;
    }

    PlasmaExtras.Menu {
        id: contextMenu
        visualParent: compact
        placement: PlasmaExtras.Menu.FloatingPopup

        PlasmaExtras.MenuItem {
            readonly property var plasmaAction: compact.enabledAction(Plasmoid.internalAction("configure"))
            visible: plasmaAction !== null
            action: plasmaAction
        }
        PlasmaExtras.MenuItem {
            readonly property var plasmaAction: compact.enabledAction(Plasmoid.internalAction("alternatives"))
            visible: plasmaAction !== null
            action: plasmaAction
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            readonly property var plasmaAction: compact.panelContainment ? compact.enabledAction(compact.panelContainment.internalAction("add widgets")) : null
            visible: plasmaAction !== null
            action: plasmaAction
        }
    }

    // The panel's own extra actions (e.g. from other widgets that add to the panel's menu),
    // then Show Panel Configuration, added when the menu opens.
    // The items are reused and never destroyed: a destroyed item takes its action out of the
    // menu a moment later, when a new item already shows that same action, so from the second
    // time on these entries would be missing.
    property var itemPool: []
    property var extraItems: []

    function openContextMenu(x, y) {
        for (const item of extraItems) {
            contextMenu.removeMenuItem(item);
        }
        extraItems = [];
        const containment = panelContainment;
        if (containment) {
            const actions = Array.from(containment.contextualActions ?? []);
            const configure = enabledAction(containment.internalAction("configure"));
            if (configure) {
                actions.push(configure);
            }
            for (const action of actions) {
                if (!action || action.visible === false) {
                    continue;
                }
                const i = extraItems.length;
                if (i === itemPool.length) {
                    itemPool.push(menuItemComponent.createObject(compact));
                }
                const item = itemPool[i];
                item.action = action;
                contextMenu.addMenuItem(item);
                extraItems.push(item);
            }
        }
        contextMenu.open(x, y);
    }

    Component {
        id: menuItemComponent
        PlasmaExtras.MenuItem {}
    }

    onPressed: mouse => {
        if (mouse.button === Qt.RightButton) {
            root.open = false;
            compact.openContextMenu(mouse.x, mouse.y);
            return;
        }
        wasExpanded = root.open;
    }
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            root.open = !wasExpanded;
        }
    }

    // Scroll anywhere on the button to change the volume
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            if (volume.item && volume.item.step) {
                volume.item.step(event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x);
            }
        }
    }

    GridLayout {
        id: layout
        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.smallSpacing

        // Leftmost, where the system tray shows its Media Player entry
        Loader {
            id: media
            readonly property bool shown: Plasmoid.configuration.showMediaIndicator && status === Loader.Ready && item.available
            visible: shown
            active: Plasmoid.configuration.showMediaIndicator
            source: "indicators/MediaIndicator.qml"
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }
        Loader {
            id: network
            readonly property bool shown: Plasmoid.configuration.showNetworkIndicator && status === Loader.Ready && item.available
            visible: shown
            active: Plasmoid.configuration.showNetworkIndicator
            source: "indicators/NetworkIndicator.qml"
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }
        Loader {
            id: volume
            readonly property bool shown: Plasmoid.configuration.showVolumeIndicator && status === Loader.Ready && item.available
            visible: shown
            source: "indicators/VolumeIndicator.qml"
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }
        Loader {
            id: battery
            readonly property bool shown: Plasmoid.configuration.showBatteryIndicator && status === Loader.Ready && item.available
            visible: shown
            active: Plasmoid.configuration.showBatteryIndicator
            source: "indicators/BatteryIndicator.qml"
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }
        Loader {
            id: notifications
            readonly property bool shown: Plasmoid.configuration.showNotificationIndicator && status === Loader.Ready && item.available
            visible: shown
            active: Plasmoid.configuration.showNotificationIndicator
            source: "indicators/NotificationIndicator.qml"
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }

        // Fallback when every indicator is hidden or unavailable
        Kirigami.Icon {
            visible: !compact.anyIndicator
            source: Plasmoid.icon
            active: compact.containsMouse
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
        }
    }
}
