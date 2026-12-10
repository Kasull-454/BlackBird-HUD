import QtQuick
import "../matugen" as Matugen

// All of KDE Matugen Colors' settings (see matugen/MatugenView.qml), opened from the Matugen
// tile. It only checks the service while on screen.
Item {
    id: page

    readonly property var matugen: root.matugen

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: i18n("Matugen")
    readonly property string subtitle: !matugen || !matugen.installed ? i18n("Not installed")
        : matugen.paused ? i18n("Automatic theming is paused") : i18n("Automatic theming is on")
    // Pause and Resume are in the view's first row
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: matugen !== null && matugen.installed

    Loader {
        anchors.fill: parent
        sourceComponent: Matugen.MatugenView {
            live: root.open && page.visible
        }
    }
}
