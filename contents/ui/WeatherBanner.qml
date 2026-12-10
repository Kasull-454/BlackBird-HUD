import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// The weather now, above the tiles and as tall as one: Modern Weather's card, in short.
// A click opens the forecast (pages/WeatherPage.qml).
Item {
    id: banner

    readonly property var weather: root.weather
    readonly property var current: weather ? weather.current : null
    readonly property bool available: weather !== null

    implicitHeight: root.tileHeight

    readonly property var gradColors: current ? weather.gradient(current.weatherCode, current.isDay)
        : ["#2563eb", "#38bdf8"]

    QQC2.AbstractButton {
        id: button
        anchors.fill: parent
        hoverEnabled: true
        padding: 0
        onClicked: root.pageRequested("weather")

        Accessible.role: Accessible.Button
        Accessible.name: banner.weather ? banner.weather.locationName : ""
        Accessible.description: banner.weather ? banner.weather.currentTempFormatted + ", " + banner.weather.currentConditionText : ""

        PC3.ToolTip.text: i18n("Hourly and 7-day forecast")
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

        background: Rectangle {
            radius: Kirigami.Units.cornerRadius * 2
            scale: Plasmoid.configuration.animateClick && button.pressed ? 0.97 : 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: banner.gradColors[0] }
                GradientStop { position: 1.0; color: banner.gradColors[1] }
            }
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

            // Lighter while hovered, like the tiles
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "white"
                opacity: button.pressed ? 0.16 : button.hovered ? 0.08 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            }
        }

        contentItem: RowLayout {
            spacing: Kirigami.Units.largeSpacing

            Image {
                readonly property int side: Math.round(banner.height * 0.62)
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.preferredWidth: side
                Layout.preferredHeight: side
                Layout.alignment: Qt.AlignVCenter
                source: banner.weather ? banner.weather.currentWeatherIcon : ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                sourceSize.width: Math.round(side * Screen.devicePixelRatio)
                sourceSize.height: Math.round(side * Screen.devicePixelRatio)
            }

            QQC2.Label {
                visible: banner.current !== null
                Layout.alignment: Qt.AlignVCenter
                text: banner.weather ? banner.weather.currentTempFormatted : ""
                color: "#ffffff"
                font.pixelSize: Math.round(banner.height * 0.4)
                font.weight: Font.Bold
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: banner.current ? 0 : Kirigami.Units.largeSpacing
                spacing: 0

                QQC2.Label {
                    Layout.fillWidth: true
                    text: banner.weather ? banner.weather.locationName : ""
                    color: "#ffffff"
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    text: !banner.weather ? "" : banner.current ? banner.weather.currentConditionText : banner.weather.stateText
                    color: "#f8fafc"
                    elide: Text.ElideRight
                    maximumLineCount: banner.current ? 1 : 2
                    wrapMode: Text.WordWrap
                }
            }

            ColumnLayout {
                visible: banner.current !== null
                Layout.rightMargin: Kirigami.Units.largeSpacing
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                QQC2.Label {
                    Layout.alignment: Qt.AlignRight
                    color: "#ffffff"
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.weight: Font.DemiBold
                    text: banner.current ? banner.weather.tr("highLow", {
                        high: banner.weather.temp(banner.current.tempMax, false),
                        low: banner.weather.temp(banner.current.tempMin, false)
                    }) : ""
                }
                QQC2.Label {
                    Layout.alignment: Qt.AlignRight
                    color: "#e2e8f0"
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    text: banner.current ? banner.weather.tr("feelsLike") + " " + banner.weather.temp(banner.current.feelsLike, true) : ""
                }
            }
        }
    }
}
