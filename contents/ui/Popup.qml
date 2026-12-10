import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// The popup, in Plasma's own popup window. BlackBird HUD opens it itself, like the system tray does:
// Plasma's automatic one isn't there for containers of widgets.
PlasmaCore.AppletPopup {
    id: popup

    popupDirection: {
        switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge:
            return Qt.BottomEdge;
        case PlasmaCore.Types.LeftEdge:
            return Qt.RightEdge;
        case PlasmaCore.Types.RightEdge:
            return Qt.LeftEdge;
        default:
            return Qt.TopEdge;
        }
    }
    margin: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersFloatingApplets) ? Kirigami.Units.largeSpacing : 0
    floating: Plasmoid.location === PlasmaCore.Types.Floating
    removeBorderStrategy: Plasmoid.location === PlasmaCore.Types.Floating
        ? PlasmaCore.AppletPopup.AtScreenEdges
        : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges
    backgroundHints: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
        ? PlasmaCore.AppletPopup.SolidBackground : PlasmaCore.AppletPopup.StandardBackground
    hideOnWindowDeactivate: root.openDialogs === 0 && !root.pinned
    visualParent: root
    appletInterface: root
    visible: root.open

    // After a short wait: a click on the panel icon closes the popup first, and must not
    // open it again
    onVisibleChanged: {
        if (visible) {
            requestActivate();
        } else {
            sync.restart();
        }
    }
    readonly property Timer sync: Timer {
        interval: 100
        onTriggered: root.open = popup.visible
    }

    mainItem: FocusScope {
        focus: true
        implicitWidth: Layout.preferredWidth
        implicitHeight: Layout.preferredHeight
        Layout.preferredWidth: Kirigami.Units.gridUnit * 25.5
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.preferredHeight: panel.fitHeight
        Layout.minimumHeight: panel.fitHeight
        Layout.maximumHeight: panel.maxHeight

        Panel {
            id: panel
            anchors.fill: parent
            focus: true
        }
    }
}
