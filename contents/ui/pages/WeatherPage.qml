import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The forecast, opened from the weather banner: Modern Weather's popup below its card (hourly,
// the details, 7 days), with its location menu and refresh at the bottom. The logic is in
// weather/WeatherControl.qml.
Item {
    id: page

    readonly property var weather: root.weather
    readonly property var current: weather ? weather.current : null
    readonly property var hourly: weather ? weather.hourly : []
    readonly property var daily: weather ? weather.daily : []

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: weather ? weather.locationName : i18n("Weather")
    readonly property string subtitle: !weather ? "" : current
        ? weather.currentTempFormatted + " · " + weather.currentConditionText : weather.stateText
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: weather !== null

    readonly property color cardColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)

    PlasmaComponents.ScrollView {
        id: scroll
        anchors {
            top: page.top
            left: page.left
            right: page.right
            bottom: footer.top
            bottomMargin: Kirigami.Units.smallSpacing
        }
        contentWidth: availableWidth
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

        ColumnLayout {
            // Clear of the scroll bar, which is drawn over the content
            width: scroll.availableWidth - (scroll.PlasmaComponents.ScrollBar.vertical.visible
                ? scroll.PlasmaComponents.ScrollBar.vertical.width + Kirigami.Units.smallSpacing : 0)
            spacing: Kirigami.Units.largeSpacing

            // No forecast yet, or an error
            ColumnLayout {
                visible: page.current === null
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.gridUnit * 3
                spacing: Kirigami.Units.mediumSpacing

                PlasmaComponents.BusyIndicator {
                    Layout.alignment: Qt.AlignHCenter
                    running: page.weather !== null && (page.weather.isLoading || page.weather.isLocating)
                    visible: running
                }
                Kirigami.Icon {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                    Layout.preferredHeight: Kirigami.Units.iconSizes.huge
                    visible: page.weather !== null && !(page.weather.isLoading || page.weather.isLocating)
                    source: page.weather && page.weather.errorMessage.length > 0 ? "dialog-warning" : "weather-clear"
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: page.weather ? page.weather.stateText : ""
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    visible: page.weather !== null && !(page.weather.isLoading || page.weather.isLocating)
                    PlasmaComponents.Button {
                        text: page.weather ? page.weather.tr("retry") : ""
                        icon.name: "view-refresh"
                        visible: page.weather !== null && page.weather.errorMessage.length > 0
                        onClicked: page.weather.refreshWeather(true)
                    }
                    PlasmaComponents.Button {
                        text: page.weather ? page.weather.tr("openSettings") : ""
                        icon.name: "configure"
                        onClicked: root.openSettings()
                    }
                }
            }

            // ---- Hourly ----
            Rectangle {
                visible: page.current !== null && page.hourly.length > 0
                Layout.fillWidth: true
                implicitHeight: hourlyCol.implicitHeight + Kirigami.Units.mediumSpacing * 2
                radius: Kirigami.Units.cornerRadius * 1.5
                color: page.cardColor

                ColumnLayout {
                    id: hourlyCol
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.mediumSpacing
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents.Label {
                        text: page.weather ? page.weather.tr("hourlyForecast") : ""
                        font.weight: Font.DemiBold
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        opacity: 0.8
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 5.2
                        orientation: ListView.Horizontal
                        spacing: Kirigami.Units.smallSpacing
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: page.hourly

                        // The wheel scrolls the hours sideways
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse
                            orientation: Qt.Vertical
                            property: "contentX"
                            rotationScale: -1
                        }

                        delegate: ColumnLayout {
                            required property var modelData
                            required property int index
                            width: Kirigami.Units.gridUnit * 3.2
                            spacing: 3

                            PlasmaComponents.Label {
                                Layout.alignment: Qt.AlignHCenter
                                font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.9
                                font.weight: index === 0 ? Font.Bold : Font.Normal
                                opacity: index === 0 ? 1.0 : 0.75
                                text: index === 0 ? page.weather.tr("now") : page.weather.isoTime(modelData.time)
                            }
                            Image {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                                sourceSize.width: Math.round(Kirigami.Units.iconSizes.medium * Screen.devicePixelRatio)
                                sourceSize.height: Math.round(Kirigami.Units.iconSizes.medium * Screen.devicePixelRatio)
                                source: page.weather.iconUrl(modelData.weatherCode, modelData.isDay)
                            }
                            PlasmaComponents.Label {
                                Layout.alignment: Qt.AlignHCenter
                                font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.85
                                color: Kirigami.Theme.linkColor
                                text: modelData.precipProb && modelData.precipProb > 0 ? modelData.precipProb + "%" : " "
                            }
                            PlasmaComponents.Label {
                                Layout.alignment: Qt.AlignHCenter
                                font.weight: Font.DemiBold
                                text: page.weather.temp(modelData.temperature, false)
                            }
                        }
                    }
                }
            }

            // ---- Details ----
            GridLayout {
                visible: page.current !== null
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Kirigami.Units.smallSpacing
                rowSpacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: page.current ? [
                        {
                            icon: page.weather.metricIconUrl("humidity"),
                            label: page.weather.tr("humidity"),
                            value: Math.round(page.current.humidity) + "%"
                        },
                        {
                            icon: page.weather.metricIconUrl("wind"),
                            label: page.weather.tr("wind"),
                            value: page.weather.wind(page.current.windSpeed) + " " + page.weather.windDirection(page.current.windDirection)
                        },
                        {
                            icon: page.weather.metricIconUrl("uv-index"),
                            label: page.weather.tr("uvIndex"),
                            value: page.current.uvIndex !== null
                                ? page.current.uvIndex.toFixed(1) + " (" + page.weather.uvLevel(page.current.uvIndex) + ")" : "--"
                        },
                        {
                            icon: page.weather.metricIconUrl("barometer"),
                            label: page.weather.tr("pressure"),
                            value: page.weather.pressure(page.current.pressure)
                        },
                        {
                            icon: page.weather.metricIconUrl("mist"),
                            label: page.weather.tr("visibility"),
                            value: page.weather.visibility(page.current.visibility)
                        },
                        {
                            icon: page.weather.metricIconUrl("sunrise"),
                            label: page.weather.tr("sunrise") + " / " + page.weather.tr("sunset"),
                            value: page.weather.isoTime(page.current.sunrise) + " / " + page.weather.isoTime(page.current.sunset)
                        }
                    ] : []

                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: metricRow.implicitHeight + Kirigami.Units.mediumSpacing * 1.6
                        radius: Kirigami.Units.cornerRadius * 1.5
                        color: page.cardColor

                        RowLayout {
                            id: metricRow
                            anchors.fill: parent
                            anchors.margins: Kirigami.Units.mediumSpacing * 0.8
                            spacing: Kirigami.Units.smallSpacing

                            Image {
                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                                sourceSize.width: Math.round(Kirigami.Units.iconSizes.smallMedium * Screen.devicePixelRatio)
                                sourceSize.height: Math.round(Kirigami.Units.iconSizes.smallMedium * Screen.devicePixelRatio)
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.9
                                    opacity: 0.7
                                    elide: Text.ElideRight
                                }
                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    text: modelData.value
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            // ---- 7 days ----
            Rectangle {
                id: dailyCard
                visible: page.current !== null && page.daily.length > 0
                Layout.fillWidth: true
                implicitHeight: dailyCol.implicitHeight + Kirigami.Units.mediumSpacing * 2
                radius: Kirigami.Units.cornerRadius * 1.5
                color: page.cardColor

                readonly property real weekMin: {
                    if (page.daily.length === 0) return 0;
                    let m = page.daily[0].tempMin;
                    for (let i = 1; i < page.daily.length; i++) m = Math.min(m, page.daily[i].tempMin);
                    return m;
                }
                readonly property real weekMax: {
                    if (page.daily.length === 0) return 1;
                    let m = page.daily[0].tempMax;
                    for (let i = 1; i < page.daily.length; i++) m = Math.max(m, page.daily[i].tempMax);
                    return Math.max(m, weekMin + 1);
                }

                ColumnLayout {
                    id: dailyCol
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.mediumSpacing
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents.Label {
                        text: page.weather ? page.weather.tr("dailyForecast") : ""
                        font.weight: Font.DemiBold
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        opacity: 0.8
                    }

                    Repeater {
                        model: page.daily
                        delegate: RowLayout {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            PlasmaComponents.Label {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                                font.weight: index === 0 ? Font.Bold : Font.Normal
                                elide: Text.ElideRight
                                text: index === 0 ? page.weather.tr("today") : page.weather.weekday(modelData.date)
                            }
                            Image {
                                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                                sourceSize.width: Math.round(Kirigami.Units.iconSizes.smallMedium * Screen.devicePixelRatio)
                                sourceSize.height: Math.round(Kirigami.Units.iconSizes.smallMedium * Screen.devicePixelRatio)
                                source: page.weather.iconUrl(modelData.weatherCode, true)
                            }
                            PlasmaComponents.Label {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.2
                                font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.9
                                color: Kirigami.Theme.linkColor
                                horizontalAlignment: Text.AlignRight
                                text: modelData.precipProbMax && modelData.precipProbMax > 0 ? modelData.precipProbMax + "%" : ""
                            }
                            PlasmaComponents.Label {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 2
                                horizontalAlignment: Text.AlignRight
                                opacity: 0.7
                                text: page.weather.temp(modelData.tempMin, false)
                            }
                            // The day's range, on the week's scale
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 6

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 3
                                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)
                                }
                                Rectangle {
                                    readonly property real span: dailyCard.weekMax - dailyCard.weekMin
                                    readonly property real startFrac: (modelData.tempMin - dailyCard.weekMin) / span
                                    readonly property real endFrac: (modelData.tempMax - dailyCard.weekMin) / span
                                    x: parent.width * startFrac
                                    width: Math.max(6, parent.width * (endFrac - startFrac))
                                    height: parent.height
                                    radius: 3
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "#38bdf8" }
                                        GradientStop { position: 1.0; color: "#f97316" }
                                    }
                                }
                            }
                            PlasmaComponents.Label {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 2
                                horizontalAlignment: Text.AlignRight
                                font.weight: Font.DemiBold
                                text: page.weather.temp(modelData.tempMax, false)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- Location, last update, refresh ----
    RowLayout {
        id: footer
        anchors {
            left: page.left
            right: page.right
            bottom: page.bottom
        }
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.ToolButton {
            id: locationButton
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            icon.name: page.weather && page.weather.useSystemLocation ? "mark-location" : "globe"
            text: page.weather ? page.weather.tr("switchLocation") : ""
            onClicked: locationMenu.popup(locationButton, 0, locationButton.height)

            PlasmaComponents.Menu {
                id: locationMenu

                PlasmaComponents.MenuItem {
                    text: page.weather ? page.weather.tr("systemLocation") : ""
                    icon.name: "mark-location"
                    checkable: true
                    checked: page.weather !== null && page.weather.useSystemLocation
                    onTriggered: page.weather.switchToSystemLocation()
                }
                PlasmaComponents.MenuSeparator {
                    visible: page.weather !== null && page.weather.savedLocations.length > 0
                }
                Instantiator {
                    model: page.weather ? page.weather.savedLocations : []
                    delegate: PlasmaComponents.MenuItem {
                        required property var modelData
                        required property int index
                        text: modelData.name + (modelData.country ? ", " + modelData.country : "")
                        icon.name: "globe"
                        checkable: true
                        checked: !page.weather.useSystemLocation
                            && Plasmoid.configuration.weatherActiveLocationIndex === index
                        onTriggered: page.weather.switchToManualLocation(index)
                    }
                    onObjectAdded: (index, object) => locationMenu.insertItem(index + 2, object)
                    onObjectRemoved: (index, object) => locationMenu.removeItem(object)
                }
                PlasmaComponents.MenuSeparator {}
                PlasmaComponents.MenuItem {
                    text: i18n("Add a location…")
                    icon.name: "list-add"
                    onTriggered: root.openSettings()
                }
            }
        }

        PlasmaComponents.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.9
            opacity: 0.6
            text: page.weather && page.weather.lastUpdated
                ? page.weather.tr("updatedAt", { time: page.weather.clock(page.weather.lastUpdated) }) + " · Open-Meteo"
                : "Open-Meteo"
        }

        PlasmaComponents.ToolButton {
            icon.name: "view-refresh"
            enabled: page.weather !== null && !page.weather.isLoading
            onClicked: page.weather.refreshWeather(true)
            display: QQC2.AbstractButton.IconOnly
            text: page.weather ? page.weather.tr("refresh") : ""
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
    }
}
