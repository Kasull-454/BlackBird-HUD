import QtQuick
import ".."

// KDE Matugen Colors: on = automatic theming runs, off = paused (the service keeps running).
// The › opens all of its settings (pages/StylePage.qml).
Tile {
    id: tile

    readonly property var matugen: root.matugen

    available: matugen !== null && matugen.installed
    checked: available && !matugen.paused
    iconName: "color-management-symbolic"
    label: i18n("Matugen")
    status: checked ? i18n("Automatic theming") : i18n("Paused")
    hasDetails: true
    detailsTooltip: i18n("KDE Matugen Colors settings")

    onActivated: matugen.setPaused(!matugen.paused)
    onDetailsRequested: root.pageRequested("style")
}
