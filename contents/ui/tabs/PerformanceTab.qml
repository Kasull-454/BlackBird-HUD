import QtQuick
import "../kstats" as KStats

// The Performance tab: KStats as a whole. Its sensors only run while it is on screen.
Item {
    id: widget

    // Set by the panel while this tab is on screen
    property bool current: false
    readonly property bool available: true

    KStats.KStatsData {
        id: stats
        active: widget.current
        onCloseRequested: root.open = false
    }

    Loader {
        anchors.fill: parent
        active: widget.current
        sourceComponent: KStats.FullRepresentation {
            rootItem: stats
            background: null
            padding: 0
        }
    }
}
