import QtCore
import Qt5Compat.GraphicalEffects

import QtQuick
import QtQuick.Dialogs
import QtQuick.Controls
import QtQuick.Layouts

import "components" as Components
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

// The settings of KDE Matugen Colors: its widget's whole view (FullRepresentation.qml, version
// 0.9.0), by Luis Bocanegra and the KDE Matugen Colors fork. GPL-3.0, see LICENSE.matugen.
// Changed for BlackBird HUD:
//   - only saves when a control is used, never while loading. (The original could overwrite
//     the Plasma styles, among others, just by being opened.)
//   - the Plasma style and icon lists show the current choice
//   - only checks the service while on screen
//   - choosing a script works with Qt 6
//   - no header: BlackBird HUD has its own. The pause button is in the first row.
//   - translatable
ColumnLayout {
    id: fullRepresentation

    // On screen
    property bool live: false
    readonly property int screenNumber: Plasmoid.containment?.screen ?? -1

    property bool backendRunning: true
    property string homeDir: StandardPaths.writableLocation(StandardPaths.HomeLocation).toString().substring(7)
    property string username: kuser.loginName

    property string execName: 'kde-matugen-colors'
    property string execPath: ""
    property string checkBackendCommand: 'ps -o user:256,pid,cmd -C ' + execName + ' --no-headers | grep -e "' + username + '" | grep -v "<defunct>" | grep -ve "--version" | awk \'{print $2}\''
    property string startBackendCommand: "setsid -f " + execPath + " >/dev/null 2>&1"
    property string autoStartBackendCommand: execPath + ' --autostart; ' + startBackendCommand
    property string backendVersionCommand: execPath + ' --version'
    property string backendVersion: ""
    property string backendVersionDisplay: backendVersion !== "" ? backendVersion : i18n("unknown")
    property string recommendedVersion: "2.3.0"
    property string versionStatus: "same"
    property string versionMessage: (versionStatus === "older"
        ? i18n("The service (<strong>%1</strong>) is older than the version this page was written for (<strong>%2</strong>). Some features may be missing or not work as intended.", backendVersionDisplay, recommendedVersion)
        : i18n("The service (<strong>%1</strong>) is newer than the version this page was written for (<strong>%2</strong>). Some features may be missing or not work as intended.", backendVersionDisplay, recommendedVersion))
    property bool showVersionMessage: false


    // used to trigger reload from parent if true
    property bool doSettingsReload

    // used to trigger a reload if the config file has changed
    property string configPath: StandardPaths.writableLocation(StandardPaths.ConfigLocation).toString().substring(7) + "/kde-matugen-colors/config.conf"
    property string checkConfigChangeCommand: "sha1sum '" + configPath.replace(/'/g, "'\\''") + "' 2> /dev/null"
    property string configSha1

    property bool showAdvanced: false

    property bool pauseMode: false

    property bool manual_fetch: false

    signal savePauseMode

    KCoreAddons.KUser {
        id: kuser
    }

    // Get a list of installed icon themes as id,name
    // - discard hidden themes
    // - discard cursor themes
    // Non escaped version: find /usr/share/icons ~/.local/share/icons -maxdepth 1 -type d -exec test -f "{}/index.theme" \; ! -exec grep -q '^Hidden=true' {}/index.theme \; -exec sh -c 'test "$(find "$1" -maxdepth 1 -type d | wc -l)" -gt 2' _ {} \; -printf '%p\n' | while read line; do echo "$(basename $line),$(grep '^Name=' $line/index.theme | sed 's/^Name=//')"; done | sort --field-separator=, --key=2n -k2,2
    property string getIconThemesCommand: "find /usr/share/icons " + homeDir + "/.local/share/icons -maxdepth 1 -type d -exec test -f \"{}/index.theme\" \\; ! -exec grep -q '^Hidden=true' {}/index.theme \\; -exec sh -c 'test \"$(find \"$1\" -maxdepth 1 -type d | wc -l)\" -gt 2' _ {} \\; -printf '%p\\n' | while read line; do echo \"$(basename $line),$(grep '^Name=' $line/index.theme | sed 's/^Name=//')\"; done | sort --field-separator=, --key=2n -k2,2"
    property string getPlasmaStylesCommand: "plasma-apply-desktoptheme --list-themes"

    ListModel {
        id: iconThemeList
    }

    ListModel {
        id: plasmaStyleList
    }

    ListModel {
        id: schemeVariantsModel
        ListElement {
            text: "Content"
            value: 0
        }
        ListElement {
            text: "Expressive"
            value: 1
        }
        ListElement {
            text: "Fidelity"
            value: 2
        }
        ListElement {
            text: "Monochrome"
            value: 3
        }
        ListElement {
            text: "Neutral"
            value: 4
        }
        ListElement {
            text: "TonalSpot"
            value: 5
        }
        ListElement {
            text: "Vibrant"
            value: 6
        }
        ListElement {
            text: "Rainbow"
            value: 7
        }
        ListElement {
            text: "FruitSalad"
            value: 8
        }
    }

    onConfigSha1Changed: {
        // trigger a reload when config changes to update view
        doSettingsReload = true;
        doSettingsReload = false;
    }

    function findExecutablePath() {
        var temp = "";
        temp = StandardPaths.findExecutable(execName).toString().substring(7);
        if (temp == "") {
            temp = StandardPaths.findExecutable(execName, homeDir + "/.local/bin").toString().substring(7);
        }
        execPath = temp;
    }

    Component.onCompleted: {
        findExecutablePath();
    }

    P5Support.DataSource {
        id: checkBackend
        engine: "executable"
        connectedSources: []

        onNewData: function (source, data) {
            var exitCode = data["exit code"];
            var exitStatus = data["exit status"];
            var stdout = data["stdout"];
            var stderr = data["stderr"];
            exited(source, exitCode, exitStatus, stdout, stderr);
            disconnectSource(source); // cmd finished
        }

        function exec(cmd) {
            checkBackend.connectSource(cmd);
        }

        signal exited(string cmd, int exitCode, int exitStatus, string stdout, string stderr)
    }

    Connections {
        target: checkBackend
        function onExited(cmd, exitCode, exitStatus, stdout, stderr) {
            backendRunning = stdout.replace('\n', '').trim().length > 0;
        }
    }

    P5Support.DataSource {
        id: checkBackendVersion
        engine: "executable"
        connectedSources: []

        onNewData: function (source, data) {
            var exitCode = data["exit code"];
            var exitStatus = data["exit status"];
            var stdout = data["stdout"];
            var stderr = data["stderr"];
            exited(source, exitCode, exitStatus, stdout, stderr);
            disconnectSource(source); // cmd finished
        }

        function exec(cmd) {
            checkBackendVersion.connectSource(cmd);
        }

        signal exited(string cmd, int exitCode, int exitStatus, string stdout, string stderr)
    }

    Connections {
        target: checkBackendVersion
        function onExited(cmd, exitCode, exitStatus, stdout, stderr) {
            backendVersion = stdout.replace('\n', '').trim();
            versionStatus = compareVersions(backendVersion, recommendedVersion);
        }
    }

    function compareVersions(version1, version2) {
        var v1 = version1.split('-')[0].split('.').map(Number);
        var v2 = version2.split('-')[0].split('.').map(Number);

        for (var i = 0; i < v1.length; ++i) {
            if (v2.length == i) {
                return 'newer';
            }
            if (v1[i] == v2[i]) {
                continue;
            } else if (v1[i] > v2[i]) {
                return 'newer';
            } else {
                return 'older';
            }
        }

        if (version1.includes('-') && !version2.includes('-')) {
            return 'older';
        } else if (!version1.includes('-') && version2.includes('-')) {
            return 'newer';
        } else if (version1.includes('-') && version2.includes('-')) {
            let suffix1 = version1.split('-')[1];
            let suffix2 = version2.split('-')[1];
            if (suffix1 > suffix2) {
                return 'newer';
            } else if (suffix1 < suffix2) {
                return 'older';
            }
        }

        return v1.length != v2.length ? 'older' : 'same';
    }

    P5Support.DataSource {
        id: checkConfigChange
        engine: "executable"
        connectedSources: []

        onNewData: function (source, data) {
            var exitCode = data["exit code"];
            var exitStatus = data["exit status"];
            var stdout = data["stdout"];
            var stderr = data["stderr"];
            exited(source, exitCode, exitStatus, stdout, stderr);
            disconnectSource(source); // cmd finished
        }

        function exec(cmd) {
            checkConfigChange.connectSource(cmd);
        }

        signal exited(string cmd, int exitCode, int exitStatus, string stdout, string stderr)
    }

    Connections {
        target: checkConfigChange
        function onExited(cmd, exitCode, exitStatus, stdout, stderr) {
            var out = stdout.replace('\n', '').trim();
            if (out != "") {
                configSha1 = out.split(" ")[0];
            }
        }
    }

    RunCommand {
        id: runCmd
        Component.onCompleted: {
            runCmd.exec(fullRepresentation.getIconThemesCommand, output => {
                if (output.exitCode !== 0) {
                    return;
                }
                fullRepresentation.parseIconThemes(output.stdout);
                runCmd.exec(fullRepresentation.getPlasmaStylesCommand, output => {
                    if (output.exitCode !== 0) {
                        return;
                    }
                    fullRepresentation.parsePlasmaStyles(output.stdout);
                });
            });
        }
    }

    // The list's length is only there so this runs again once the list is filled
    function indexOfName(list, name, count) {
        for (let i = 0; i < count; i++) {
            if (list.get(i).name === name) {
                return i;
            }
        }
        return -1;
    }

    function parseIconThemes(stdout) {
        var lines = stdout.trim().split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].toString().split(",");
            // discard lines that are not actual themes e.g default,
            if (line.length === 2 && line[1] !== '') {
                iconThemeList.append({
                    "name": line[0],
                    "label": line[1]
                });
            }
        }
    }

    function parsePlasmaStyles(stdout) {
        var lines = stdout.trim().split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].toString().trim().split(" ");
            if (line[0] !== "*") {
                continue;
            }
            const theme = line[1];
            if (theme) {
                plasmaStyleList.append({
                    "name": theme
                });
            }
        }
    }

    PlasmaExtras.Representation {
        id: rootRep
        collapseMarginsHint: true

        Layout.fillWidth: true
        Layout.fillHeight: true

        background: null
        padding: 0

        ColumnLayout {
            id: rootContent
            anchors.fill: parent

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: fullRepresentation.pauseMode ? i18n("Automatic theming is paused") : i18n("Automatic theming is on")
                    elide: Text.ElideRight
                }
                PlasmaComponents3.Button {
                    icon.name: fullRepresentation.pauseMode ? "media-playback-start" : "media-playback-pause"
                    text: fullRepresentation.pauseMode ? i18n("Resume") : i18n("Pause")
                    onClicked: {
                        fullRepresentation.pauseMode = !fullRepresentation.pauseMode;
                        fullRepresentation.savePauseMode();
                    }
                }
            }

            ScrollView {
                id: scrollView
                Layout.fillHeight: true
                Layout.fillWidth: true

                topPadding: Kirigami.Units.smallSpacing
                bottomPadding: Kirigami.Units.smallSpacing

                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                contentWidth: availableWidth - contentItem.leftMargin - contentItem.rightMargin

                // scroll ScrollView to the bottom
                // https://stackoverflow.com/a/64449107
                function scrollToBottom() {
                    ScrollBar.vertical.position = 1.0 - ScrollBar.vertical.size;
                }

                function scrollToTop() {
                    ScrollBar.vertical.position = 0;
                }

                contentItem: ListView {
                    id: listView
                    // reserve space for the scrollbar
                    property var sideMargin: Kirigami.Units.mediumSpacing

                    leftMargin: sideMargin
                    rightMargin: sideMargin
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    model: 1
                    // width: rootContent.width

                    delegate: ColumnLayout {
                        id: mainLayout
                        // Inherit theme from parent, without this colors don't change on light/dark switch
                        Kirigami.Theme.inherit: true
                        anchors.left: parent.left
                        anchors.right: parent.right

                        property var dividerColor: Kirigami.Theme.textColor
                        property var dividerOpacity: 0.1
                        property var controlHeight: 36
                        property var controlWidth: 48
                        property var textAreaPadding: 10

                        property var materialYouData: null
                        property var materialYouDataString: null

                        property bool doSettingsReload: fullRepresentation.doSettingsReload
                        property bool showAdvanced: fullRepresentation.showAdvanced
                        property bool pauseMode: fullRepresentation.pauseMode

                        onDoSettingsReloadChanged: {
                            if (doSettingsReload) {
                                destroySettings();
                                createSettings();
                                // FIXME: really should figure this red thing out...
                                if (settings.color_last === "red") {
                                    settings.color_last = "#d0265c";
                                }
                            }
                        }
                        Connections {
                            target: fullRepresentation
                            function onSavePauseMode() {
                                settings.pause_mode = fullRepresentation.pauseMode;
                            }
                        }
                        onMaterialYouDataChanged: {
                            if (materialYouData != null && materialYouDataString != null) {
                                if (JSON.stringify(materialYouData) !== materialYouDataString) {
                                }
                                materialYouDataString = JSON.stringify(materialYouData);
                            }
                        }

                        Component.onCompleted: {
                            createSettings();
                            readKDEMatugenData.exec();
                            statupTimer.start();
                        }

                        Timer {
                            interval: 1000
                            triggeredOnStart: true
                            running: fullRepresentation.live
                            repeat: true
                            onTriggered: {
                                checkConfigChange.exec(checkConfigChangeCommand);
                                readKDEMatugenData.exec();
                                fullRepresentation.pauseMode = settings.pause_mode;
                            }
                        }

                        Timer {
                            interval: 2000
                            triggeredOnStart: true
                            running: fullRepresentation.live
                            repeat: true
                            onTriggered: {
                                checkBackend.exec(checkBackendCommand);
                                findExecutablePath();
                                if (execPath !== "") {
                                    checkBackendVersion.exec(backendVersionCommand);
                                }
                            }
                        }

                        // read settings file
                        // save relevant configs with _last suffix to recover them after reenable
                        property var settings: settingsComponent.createObject(mainLayout)
                        Component {
                            id: settingsComponent
                            MatugenSettings {}
                        }

                        function createSettings() {
                            settings = settingsComponent.createObject(mainLayout);
                            customTextColorsCheck.checked = settings.custom_colors_list == "";
                            customColorCheck.checked = settings.color == "";
                        }

                        function destroySettings() {
                            if (settings) {
                                settings.destroy();
                            }
                        }

                        function saveCustomColorsList() {
                            var colors = [];
                            for (var i = 0; i < colorPickerRepeater.count; i++) {
                                var colorBtn = colorPickerRepeater.itemAt(i);
                                colors.push(colorBtn.color.toString());
                            }
                            // do not re-enable custom colors if is disabled
                            if (customTextColorsCheck.checked) {
                                settings.custom_colors_list = "";
                            } else {
                                settings.custom_colors_list = colors.join(" ");
                                settings.custom_colors_list_last = colors.join(" ");
                            }
                        }

                        P5Support.DataSource {
                            id: readKDEMatugenData
                            engine: "executable"
                            connectedSources: []

                            onNewData: function (source, data) {
                                var exitCode = data["exit code"];
                                var exitStatus = data["exit status"];
                                var stdout = data["stdout"];
                                var stderr = data["stderr"];
                                exited(source, exitCode, exitStatus, stdout, stderr);
                                disconnectSource(source); // cmd finished
                            }

                            function exec() {
                                readKDEMatugenData.connectSource("cat /tmp/kde-matugen-colors-" + username + ".json");
                            }

                            signal exited(string cmd, int exitCode, int exitStatus, string stdout, string stderr)
                        }

                        Connections {
                            target: readKDEMatugenData
                            function onExited(cmd, exitCode, exitStatus, stdout, stderr) {
                                try {
                                    materialYouData = JSON.parse(stdout);
                                } catch (error) {
                                    if (error instanceof SyntaxError) {
                                    } else {
                                        throw error;
                                    }
                                }
                            }
                        }

                        Kirigami.InlineMessage {
                            Layout.fillWidth: true
                            type: Kirigami.MessageType.Error
                            visible: !backendRunning

                            text: i18n("Backend is not running. This Plasmoid requires <a href=\"https://github.com/luisbocanegra/kde-material-you-colors\">kde-matugen-colors</a> to be installed and running to work.")

                            onLinkActivated: link => Qt.openUrlExternally(link)

                            actions: [
                                Kirigami.Action {
                                    icon.name: "media-playback-start"
                                    text: i18n("Start")
                                    onTriggered: {
                                        findExecutablePath();
                                        checkBackend.exec(startBackendCommand);
                                    }
                                },
                                Kirigami.Action {
                                    icon.name: "media-playback-start"
                                    text: i18n("Start && enable Autostart")
                                    onTriggered: {
                                        findExecutablePath();
                                        checkBackend.exec(autoStartBackendCommand);
                                    }
                                },
                                Kirigami.Action {
                                    icon.name: "help-about-symbolic"
                                    text: i18n("Install guide")
                                    onTriggered: {
                                        Qt.openUrlExternally("https://github.com/luisbocanegra/kde-material-you-colors#installing");
                                    }
                                }
                            ]
                        }

                        PlasmaExtras.Heading {
                            level: 5
                            // visible: execPath == ""
                            Layout.preferredWidth: mainLayout.width
                            text: i18n("Backend not found in system PATH or ~/.local/bin. If installed somewhere else, make sure to execute outside python environment with -a/-cl argument\ne.g /tmp/testenv/bin/kde-matugen-colors -cl")
                            Layout.alignment: Qt.AlignHCenter
                            color: Kirigami.Theme.neutralTextColor
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            visible: fullRepresentation.execPath == ""
                        }

                        // NORMAL SETTINGS
                        ColumnLayout {
                            visible: !fullRepresentation.showAdvanced
                            Layout.preferredWidth: mainLayout.width
                            spacing: Kirigami.Units.smallSpacing

                            RowLayout {
                                Item {
                                    Layout.fillWidth: true
                                }
                                // visible: fullRepresentation.versionStatus !== "same"
                                visible: fullRepresentation.showVersionMessage
                                TextEdit {
                                    Layout.fillWidth: true
                                    text: fullRepresentation.versionMessage
                                    wrapMode: Text.WordWrap
                                    textFormat: TextEdit.RichText
                                    readOnly: true

                                    color: Kirigami.Theme.textColor
                                    selectedTextColor: Kirigami.Theme.highlightedTextColor
                                    selectionColor: Kirigami.Theme.highlightColor

                                    onLinkActivated: url => Qt.openUrlExternally(url)

                                    HoverHandler {
                                        acceptedButtons: Qt.NoButton
                                        cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    }
                                }

                                ToolButton {
                                    // PlasmaComponents3 one doesnt take colors??
                                    icon.name: "dialog-warning"
                                    visible: fullRepresentation.showVersionMessage
                                    opacity: 0.8
                                    Kirigami.Theme.inherit: false
                                    Kirigami.Theme.textColor: Kirigami.Theme.neutralTextColor
                                    Kirigami.Theme.highlightColor: Kirigami.Theme.neutralTextColor

                                    hoverEnabled: true
                                    onClicked: {
                                        fullRepresentation.showVersionMessage = !fullRepresentation.showVersionMessage;
                                    }
                                    Layout.alignment: Qt.AlignHRight | Qt.AlignTop

                                    PlasmaComponents3.ToolTip {
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("Tap to hide")
                                    }
                                }
                            }

                            // COLOR SELECTION FROM WALLPAPER OR CUSTOM COLOR
                            RowLayout {
                                Item {
                                    Layout.fillWidth: true
                                }
                                PlasmaExtras.Heading {
                                    level: 1
                                    text: i18n("Colors source")
                                }

                                ToolButton { // PlasmaComponents3 one doesnt take colors??
                                    id: versionInfoBtn
                                    icon.name: "dialog-warning"
                                    visible: !fullRepresentation.showVersionMessage && fullRepresentation.versionStatus !== "same" && fullRepresentation.execPath !== ""
                                    opacity: 0.8
                                    Kirigami.Theme.inherit: false
                                    Kirigami.Theme.textColor: Kirigami.Theme.neutralTextColor
                                    Kirigami.Theme.highlightColor: Kirigami.Theme.neutralTextColor

                                    hoverEnabled: true
                                    onClicked: {
                                        fullRepresentation.showVersionMessage = !fullRepresentation.showVersionMessage;
                                    }
                                    PlasmaComponents3.ToolTip {
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("Tap to show")
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("From Wallpaper")
                                }

                                PlasmaComponents3.CheckBox {
                                    id: customColorCheck
                                    onToggled: {
                                        settings.color = checked ? "" : settings.color_last;
                                    }
                                }

                                // Monitor number when wallpaper colors is enabled
                                PlasmaComponents3.Label {
                                    visible: settings.color == ""
                                    text: i18n("on screen")
                                }

                                PlasmaComponents3.TextField {
                                    id: monitorNumber
                                    visible: settings.color == ""
                                    Layout.preferredWidth: controlWidth
                                    placeholderText: "0-?"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseInt(settings.monitor)
                                    // Layout.fillWidth: true
                                    validator: IntValidator {
                                        bottom: 0
                                    }

                                    onAccepted: {
                                        settings.monitor = parseInt(text);
                                        // reset color selection
                                        settings.ncolor = 0;
                                    }
                                }

                                PlasmaComponents3.Button {
                                    id: screenInfoBtn
                                    visible: (fullRepresentation.screenNumber !== -1 && settings.color === "")
                                    opacity: 0.7
                                    text: i18n("This screen")

                                    hoverEnabled: true
                                    onClicked: {
                                        settings.monitor = fullRepresentation.screenNumber;
                                    }

                                    PlasmaComponents3.ToolTip {
                                        id: screenInfoPopup
                                        x: screenInfoBtn.width / 2
                                        y: screenInfoBtn.height
                                        text: i18n("This widget is on screen %1", fullRepresentation.screenNumber)
                                    }
                                }
                            }

                            // Color selection
                            RowLayout {
                                Layout.preferredWidth: mainLayout.width
                                RowLayout {
                                    id: selectColorLayout
                                    PlasmaComponents3.Label {
                                        id: selectColorLabel
                                        text: i18n("Select color")
                                    }
                                    // Button to manually fetch the colors on screen //
                                    Timer {
                                        id: fetchTimer
                                        interval: 2000
                                        onTriggered: {
                                            settings.fetch_colors = false;
                                        }
                                    }
                                    RowLayout {
                                        PlasmaComponents3.Button {
                                            text: i18n("Fetch colors")
                                            icon.name: 'refreshstructure'
                                            onClicked: {
                                                settings.fetch_colors = true;
                                                fetchTimer.restart();
                                            }
                                            PlasmaComponents3.ToolTip {
                                                text: i18n("Manually fetch the colors on the current wallpaper")
                                            }
                                        }
                                    }
                                }

                                // Single color picker when color is not empty
                                Components.CustomColorButton { // Components.Custom
                                    id: colorButton
                                    Layout.alignment: Qt.AlignRight
                                    visible: settings.color !== ""
                                    showAlphaChannel: false
                                    dialogTitle: i18n("Choose source color")
                                    Layout.preferredHeight: controlHeight
                                    Layout.preferredWidth: controlWidth
                                    color: settings.color ? settings.color : settings.color_last
                                    onAccepted: {
                                        settings.color = color.toString();
                                        settings.color_last = settings.color;
                                    }
                                }

                                // Choose color from wallpaper when colors is not set
                                // IDEA: center buttons in separate row maybe?
                                GridLayout {
                                    //PlasmaComponents3.ScrollView
                                    property var gridSpacing: Kirigami.Units.mediumSpacing
                                    visible: settings.color === ""
                                    columns: Math.floor((mainLayout.width - selectColorLayout.width) / (controlHeight * .75 + gridSpacing))
                                    rowSpacing: gridSpacing
                                    columnSpacing: gridSpacing

                                    Layout.alignment: Qt.AlignRight

                                    Repeater {
                                        id: circleRepeater
                                        model: materialYouData ? Object.keys(materialYouData.best) : []
                                        delegate: Item {
                                            Layout.preferredWidth: controlHeight * .75
                                            Layout.preferredHeight: controlHeight * .75

                                            property string color1: Kirigami.ColorUtils.brightnessForColor(materialYouData.best[index]) === Kirigami.ColorUtils.Dark ? "#ffffff" : "#000000"
                                            property string hoverColor: Kirigami.ColorUtils.tintWithAlpha(materialYouData.best[index], color1, .18)
                                            property string selectColor: Kirigami.ColorUtils.tintWithAlpha(materialYouData.best[index], color1, .7)

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: parent.height

                                                color: settings.ncolor == index ? circleRepeater.itemAt(index).selectColor : materialYouData.best[index]
                                                border.width: parent.width / 4
                                                border.color: materialYouData.best[index]
                                            }

                                            DropShadow {
                                                anchors.fill: circleRepeater.itemAt(index).children[0]
                                                source: circleRepeater.itemAt(index).children[0]
                                                verticalOffset: 0.5
                                                radius: 4
                                                // samples: 5
                                                color: "#80000000"
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: true

                                                onEntered: {
                                                    circleRepeater.itemAt(index).children[0].border.color = circleRepeater.itemAt(index).hoverColor;
                                                    if (index != settings.ncolor) {
                                                        circleRepeater.itemAt(index).children[0].color = circleRepeater.itemAt(index).hoverColor;
                                                    }
                                                }

                                                onExited: {
                                                    circleRepeater.itemAt(index).children[0].border.color = materialYouData.best[index];
                                                    if (index != settings.ncolor) {
                                                        circleRepeater.itemAt(index).children[0].color = materialYouData.best[index];
                                                    }
                                                }

                                                onClicked: {
                                                    settings.ncolor = index;

                                                    for (let i = 0; i < circleRepeater.count; i++) {
                                                        if (i == settings.ncolor) {
                                                            circleRepeater.itemAt(i).children[0].color = circleRepeater.itemAt(index).selectColor;
                                                        } else {
                                                            circleRepeater.itemAt(i).children[0].color = materialYouData.best[i];
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            // TEXT COLORS SECTION
                            RowLayout {
                                Item {
                                    Layout.fillWidth: true
                                }

                                PlasmaExtras.Heading {
                                    id: headingTextColors
                                    level: 1
                                    text: i18n("Text colors")
                                }

                                PlasmaComponents3.ToolButton {
                                    id: textColorsHelpBtn
                                    icon.name: "help-hint"
                                    opacity: 0.7

                                    hoverEnabled: true
                                    onClicked: textColorsHelpPopup.show()

                                    PlasmaComponents3.ToolTip {
                                        id: textColorsHelpPopup
                                        x: textColorsHelpBtn.width / 2
                                        y: textColorsHelpBtn.height
                                        text: i18n("Applies to <strong>Konsole</strong>, <strong>Pywal</strong>, <strong>KSyntaxHighlighting</strong>")
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                            }

                            // Enable/disable taking text colors from wallpaper
                            RowLayout {
                                PlasmaComponents3.Label {
                                    id: customTextColorsLabel
                                    text: i18n("From Wallpaper/color")
                                    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                                }
                                PlasmaComponents3.CheckBox {
                                    id: customTextColorsCheck

                                    onToggled: {
                                        settings.custom_colors_list = checked ? "" : settings.custom_colors_list_last;
                                    }
                                }
                            }

                            // Show color picker buttons when custom_colors_list is not set

                            // Row of color pickers
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                visible: settings.custom_colors_list !== ""
                                Repeater {
                                    id: colorPickerRepeater
                                    model: 7
                                    delegate: Components.CustomColorButton {
                                        showAlphaChannel: false
                                        dialogTitle: i18n("Choose custom color")
                                        Layout.preferredHeight: controlHeight
                                        Layout.preferredWidth: controlWidth
                                        property var colorList: settings.custom_colors_list ? settings.custom_colors_list : settings.custom_colors_list_last
                                        color: colorList.split(" ")[index]

                                        onAccepted: {
                                            let colors = settings.custom_colors_list.split(" ");
                                            colors[index] = color;
                                            if (customTextColorsCheck.checked) {
                                                settings.custom_colors_list = "";
                                            } else {
                                                settings.custom_colors_list = colors.join(" ");
                                                settings.custom_colors_list_last = colors.join(" ");
                                            }
                                        }
                                    }
                                }
                                // Component.onCompleted: saveCustomColorsList()
                            }

                            // Row of non clickable colors from a color or wallpaper
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                visible: settings.custom_colors_list === ""
                                Repeater {
                                    model: materialYouData ? Object.keys(materialYouData.pywal.dark.colors).slice(1, 8) : []

                                    delegate: Item {
                                        Layout.preferredWidth: controlHeight * .75
                                        Layout.preferredHeight: controlHeight * .75

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: parent.height
                                            color: materialYouData.pywal.dark.colors["color" + (index + 1).toString()]
                                        }
                                    }
                                }
                            }

                            // PYWAL
                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Apply to Pywal")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    id: enablePywal
                                    checked: settings.pywal

                                    onToggled: {
                                        settings.pywal = checked;
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Apply to Konsole")
                                    Layout.alignment: Qt.AlignLeft
                                    // Layout.fillWidth: true
                                }

                                PlasmaComponents3.CheckBox {
                                    id: enableKonsole
                                    checked: !settings.disable_konsole

                                    onToggled: {
                                        settings.disable_konsole = !checked;
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            // DARK MODE
                            RowLayout {
                                Item {
                                    Layout.fillWidth: true
                                }
                                PlasmaExtras.Heading {
                                    id: headingDarkMode
                                    level: 1
                                    text: i18n("Dark mode")
                                }

                                PlasmaComponents3.ToolButton {
                                    id: darkModeHelpBtn
                                    icon.name: "help-hint"
                                    opacity: 0.7

                                    hoverEnabled: true
                                    onClicked: darkModeHelpPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: darkModeHelpPopup
                                        x: darkModeHelpBtn.width / 2
                                        y: darkModeHelpBtn.height
                                        text: i18n("<strong>Follow color scheme</strong> applies only for Material You color schemes when changed by you or other programs")
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                            }
                            // Headings
                            RowLayout {
                                Layout.preferredWidth: mainLayout.width
                                ColumnLayout {
                                    Layout.preferredWidth: mainLayout.width / 2

                                    PlasmaExtras.Heading {
                                        text: "Plasma"
                                        Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                                        Layout.preferredWidth: parent.width
                                        color: Kirigami.Theme.textColor
                                        wrapMode: Text.WordWrap
                                        horizontalAlignment: Text.AlignHCenter
                                        level: 2
                                    }
                                }

                                ColumnLayout {
                                    Layout.preferredWidth: mainLayout.width / 2

                                    PlasmaExtras.Heading {
                                        text: "Konsole, Pywal, KSyntaxHighlighting"
                                        Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                                        Layout.preferredWidth: parent.width
                                        color: Kirigami.Theme.textColor
                                        wrapMode: Text.WordWrap
                                        horizontalAlignment: Text.AlignHCenter
                                        level: 2
                                    }
                                }
                            }
                            // plasma dark
                            RowLayout {
                                Layout.preferredWidth: mainLayout.width
                                ColumnLayout {
                                    Layout.preferredWidth: mainLayout.width / 2
                                    Layout.alignment: Qt.AlignBottom

                                    ButtonGroup {
                                        id: plasmaModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        id: plasmaEnableDark
                                        checked: !settings.light && !settings.plasma_follows_scheme
                                        text: i18n("Enabled")
                                        onClicked: {
                                            settings.light = false;
                                            settings.plasma_follows_scheme = false;
                                        }
                                        ButtonGroup.group: plasmaModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        checked: settings.light && !settings.plasma_follows_scheme
                                        text: i18n("Disabled")
                                        onClicked: {
                                            settings.light = true;
                                            settings.plasma_follows_scheme = false;
                                        }

                                        ButtonGroup.group: plasmaModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        id: plasmaFollowScheme
                                        checked: settings.plasma_follows_scheme
                                        text: i18n("Follow color scheme")
                                        onClicked: {
                                            settings.plasma_follows_scheme = true;
                                        }
                                        ButtonGroup.group: plasmaModeGroup
                                    }
                                }

                                ColumnLayout {
                                    Layout.preferredWidth: mainLayout.width / 2
                                    Layout.alignment: Qt.AlignTop

                                    ButtonGroup {
                                        id: pywalModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        id: pywalEnableDark
                                        checked: !settings.pywal_light && !settings.pywal_follows_scheme
                                        text: i18n("Enabled")
                                        onClicked: {
                                            settings.pywal_light = false;
                                            settings.pywal_follows_scheme = false;
                                        }
                                        ButtonGroup.group: pywalModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        checked: settings.pywal_light && !settings.pywal_follows_scheme
                                        text: i18n("Disabled")
                                        onClicked: {
                                            settings.pywal_light = true;
                                            settings.pywal_follows_scheme = false;
                                        }

                                        ButtonGroup.group: pywalModeGroup
                                    }

                                    PlasmaComponents3.RadioButton {
                                        id: pywalFollowScheme
                                        checked: settings.pywal_follows_scheme
                                        text: i18n("Follow color scheme")
                                        onClicked: {
                                            settings.pywal_follows_scheme = true;
                                        }
                                        ButtonGroup.group: pywalModeGroup
                                    }
                                }
                            }
                            // pywal dark

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Color scheme")
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Flow {
                                Layout.preferredWidth: mainLayout.width
                                spacing: 6

                                ButtonGroup {
                                    id: buttonGroup
                                }

                                Repeater {
                                    model: schemeVariantsModel

                                    PlasmaComponents3.Button {
                                        checkable: true
                                        ButtonGroup.group: buttonGroup
                                        text: checked ? model.text : model.text
                                        checked: index === settings.scheme_variant
                                        onClicked: {
                                            settings.scheme_variant = index;
                                        }
                                    }
                                }
                            }

                            // Chroma mult
                            RowLayout {
                                width: parent.width
                                Layout.fillWidth: true

                                PlasmaComponents3.Label {
                                    text: i18n("Colorfulness")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    id: lightBlend
                                    value: settings.chroma_multiplier
                                    from: 0
                                    to: 10
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.chroma_multiplier = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.TextField {
                                    id: lightBlendManual
                                    Layout.preferredWidth: controlWidth
                                    placeholderText: "0-10"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseFloat(settings.chroma_multiplier)

                                    validator: DoubleValidator {
                                        bottom: 0
                                        top: 10
                                        decimals: 2
                                        notation: DoubleValidator.StandardNotation
                                    }

                                    onAccepted: {
                                        settings.chroma_multiplier = parseFloat(text);
                                    }
                                }
                            }

                            // Tone mult
                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Brightness")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    id: darkBlend
                                    value: settings.tone_multiplier
                                    from: 0.0
                                    to: 1.5
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.tone_multiplier = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.TextField {
                                    id: darkBlendManual
                                    Layout.preferredWidth: controlWidth
                                    placeholderText: "0-4"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseFloat(settings.tone_multiplier)

                                    validator: DoubleValidator {
                                        bottom: 0.0
                                        top: 1.5
                                        decimals: 2
                                        notation: DoubleValidator.StandardNotation
                                    }

                                    onAccepted: {
                                        settings.tone_multiplier = parseFloat(text);
                                    }
                                }
                            }

                            PlasmaComponents3.ToolButton {
                                Layout.alignment: Qt.AlignHCenter
                                text: fullRepresentation.showAdvanced ? i18n("Hide advanced settings") : i18n("Show advanced settings")
                                icon.name: 'configure'
                                checked: fullRepresentation.showAdvanced
                                onClicked: {
                                    fullRepresentation.showAdvanced = !fullRepresentation.showAdvanced;
                                }
                            }
                        }

                        // ADVANCED SECTION
                        ColumnLayout {
                            id: advancedSection
                            visible: fullRepresentation.showAdvanced
                            Layout.preferredWidth: mainLayout.width

                            onVisibleChanged: {
                                if (visible) {
                                    scrollTimer.start();
                                }
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Plasma style")
                                Layout.alignment: Qt.AlignHCenter
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Dark")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.ComboBox {
                                    id: plasmaStyleDarkCombo
                                    model: plasmaStyleList
                                    textRole: "name"
                                    Layout.fillWidth: true
                                    valueRole: "name"
                                    currentIndex: fullRepresentation.indexOfName(plasmaStyleList, settings.plasma_style_dark, plasmaStyleList.count)
                                    displayText: currentIndex < 0 ? (settings.plasma_style_dark || i18n("Not set")) : currentText

                                    onActivated: index => {
                                        settings.plasma_style_dark = model.get(index)["name"];
                                    }

                                    // Prevent starting scrolling on collapsed combobox
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onWheel: {}
                                        onClicked: parent.popup.open()
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Light")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.ComboBox {
                                    id: plasmaStyleLightCombo
                                    model: plasmaStyleList
                                    textRole: "name"
                                    Layout.fillWidth: true
                                    valueRole: "name"
                                    currentIndex: fullRepresentation.indexOfName(plasmaStyleList, settings.plasma_style_light, plasmaStyleList.count)
                                    displayText: currentIndex < 0 ? (settings.plasma_style_light || i18n("Not set")) : currentText

                                    onActivated: index => {
                                        settings.plasma_style_light = model.get(index)["name"];
                                    }

                                    // Prevent starting scrolling on collapsed combobox
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onWheel: {}
                                        onClicked: parent.popup.open()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            // Icon themes
                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Icon theme")
                                Layout.alignment: Qt.AlignHCenter
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Dark")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.ComboBox {
                                    id: iconThemeDarkCombo
                                    model: iconThemeList
                                    textRole: "label"
                                    Layout.fillWidth: true
                                    valueRole: "name"
                                    currentIndex: fullRepresentation.indexOfName(iconThemeList, settings.iconsdark, iconThemeList.count)
                                    displayText: currentIndex < 0 ? (settings.iconsdark || i18n("Not set")) : currentText
                                    popup.height: 300

                                    onActivated: index => {
                                        settings.iconsdark = model.get(index)["name"];
                                    }

                                    // Prevent starting scrolling on collapsed combobox
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onWheel: {}
                                        onClicked: parent.popup.open()
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Light")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.ComboBox {
                                    id: iconThemeLightCombo
                                    model: iconThemeList
                                    textRole: "label"
                                    Layout.fillWidth: true
                                    valueRole: "name"
                                    currentIndex: fullRepresentation.indexOfName(iconThemeList, settings.iconslight, iconThemeList.count)
                                    displayText: currentIndex < 0 ? (settings.iconslight || i18n("Not set")) : currentText
                                    popup.height: 300

                                    onActivated: index => {
                                        settings.iconslight = model.get(index)["name"];
                                    }

                                    // Prevent starting scrolling on collapsed combobox
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onWheel: {}
                                        onClicked: parent.popup.open()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            // DECO QT THEME
                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Titlebar, Toolbar & Window Decorations")
                                Layout.preferredWidth: parent.width
                                color: Kirigami.Theme.textColor
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                PlasmaExtras.Heading {
                                    level: 4
                                    text: i18n("Titlebar opacity")
                                    // Layout.alignment: Qt.AlignHCenter
                                }
                                PlasmaComponents3.ToolButton {
                                    id: titlebarOpacityHelpBtn
                                    icon.name: "help-hint"
                                    opacity: 0.7

                                    hoverEnabled: true
                                    onClicked: titlebarOpacityHelpPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: titlebarOpacityHelpPopup
                                        x: titlebarOpacityHelpBtn.width / 2
                                        y: titlebarOpacityHelpBtn.height
                                        text: i18n("Requires <strong>Klassy</strong> or <strong>Sierra Breeze Enhanced</strong> window decoration")
                                    }
                                }
                            }

                            RowLayout {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                PlasmaComponents3.Label {
                                    text: i18n("Override titlebar opacity")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    id: titleBarOpacityOverride
                                    checked: settings.titlebar_opacity_override

                                    onToggled: {
                                        settings.titlebar_opacity_override = checked;
                                    }
                                }
                            }

                            RowLayout {
                                enabled: titleBarOpacityOverride.checked
                                PlasmaComponents3.Label {
                                    text: i18n("Light")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    value: settings.titlebar_opacity
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.titlebar_opacity = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.SpinBox {
                                    from: 0
                                    to: 100
                                    value: settings.titlebar_opacity
                                    onValueModified: {
                                        settings.titlebar_opacity = value;
                                    }
                                }
                            }

                            RowLayout {
                                enabled: titleBarOpacityOverride.checked
                                PlasmaComponents3.Label {
                                    text: i18n("Dark")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    value: settings.titlebar_opacity_dark
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.titlebar_opacity_dark = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.SpinBox {
                                    from: 0
                                    to: 100
                                    value: settings.titlebar_opacity_dark
                                    onValueModified: {
                                        settings.titlebar_opacity_dark = value;
                                    }
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                PlasmaExtras.Heading {
                                    level: 4
                                    text: i18n("Toolbar opacity")
                                    // Layout.alignment: Qt.AlignHCenter
                                }
                                PlasmaComponents3.ToolButton {
                                    id: toolbarOpacityHelpBtn
                                    icon.name: "help-hint"
                                    opacity: 0.7

                                    hoverEnabled: true
                                    onClicked: toolbarOpacityHelpPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: toolbarOpacityHelpPopup
                                        x: toolbarOpacityHelpBtn.width / 2
                                        y: toolbarOpacityHelpBtn.height
                                        text: i18n("Requires <strong>Lightly</strong> Application Style")
                                    }
                                }
                            }


                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Light")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    value: settings.toolbar_opacity
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.toolbar_opacity = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.SpinBox {
                                    from: 0
                                    to: 100
                                    value: settings.toolbar_opacity
                                    onValueModified: {
                                        settings.toolbar_opacity = value;
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Dark")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    value: settings.toolbar_opacity_dark
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.toolbar_opacity_dark = Math.round(value * 10) / 10;
                                    }
                                }

                                PlasmaComponents3.SpinBox {
                                    from: 0
                                    to: 100
                                    value: settings.toolbar_opacity_dark
                                    onValueModified: {
                                        settings.toolbar_opacity_dark = value;
                                    }
                                }
                            }

                            RowLayout {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                PlasmaComponents3.Label {
                                    text: i18n("Tint Sierra Breeze window decoration buttons")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    id: enableSbeColor
                                    checked: settings.sierra_breeze_buttons_color

                                    onToggled: {
                                        settings.sierra_breeze_buttons_color = checked;
                                    }
                                }
                            }

                            // klassy outline color
                            RowLayout {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                PlasmaComponents3.Label {
                                    text: i18n("Tint Klassy window decoration outline")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    id: enableKlassyOutlineColor
                                    checked: settings.klassy_windeco_outline

                                    onToggled: {
                                        settings.klassy_windeco_outline = checked;
                                    }
                                }
                            }

                            RowLayout {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                PlasmaComponents3.Label {
                                    text: i18n("Tint KDE Rounded Corners desktop effect window outline")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    id: enableKdeRoundedCornersEffectOutline
                                    checked: settings.kde_rounded_corners_effect_outline

                                    onToggled: {
                                        settings.kde_rounded_corners_effect_outline = checked;
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Match Titlebar")
                                    Layout.alignment: Qt.AlignLeft
                                    color: Kirigami.Theme.textColor
                                    wrapMode: Text.WordWrap
                                }

                                PlasmaComponents3.TextField {
                                    placeholderText: i18n("Window class names e.g konsole alacritty kitty")
                                    Layout.fillWidth: true
                                    text: settings.darker_window_list

                                    onAccepted: {
                                        settings.darker_window_list = text;
                                    }
                                }
                                PlasmaComponents3.ToolButton {
                                    id: matchTitlebarOpacityHelpBtn
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: matchTitlebarOpacityHelpPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: matchTitlebarOpacityHelpPopup
                                        x: matchTitlebarOpacityHelpBtn.width / 2
                                        y: matchTitlebarOpacityHelpBtn.height
                                        text: i18n("Match Titlebar and Window color for these themed windows (space separated)")
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                PlasmaExtras.Heading {
                                    level: 1
                                    text: i18n("Run script")
                                    // Layout.alignment: Qt.AlignHCenter
                                }
                                PlasmaComponents3.ToolButton {
                                    id: scriptInfoBtn
                                    icon.name: "help-hint"
                                    opacity: 0.7

                                    hoverEnabled: true
                                    onClicked: scriptInfoPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: scriptInfoPopup
                                        x: scriptInfoBtn.width / 2
                                        y: scriptInfoBtn.height
                                        text: i18n("Absolute path of script to be executed on start or wallpaper/dark/light/settings change")
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Script")
                                }
                                PlasmaComponents3.TextField {
                                    placeholderText: i18n("e.g. %1", homeDir + "/scripts/script.sh")
                                    Layout.fillWidth: true
                                    text: settings.on_change_hook
                                    onAccepted: {
                                        settings.on_change_hook = text;
                                    }
                                }
                                PlasmaComponents3.Button {
                                    icon.name: "document-open"
                                    onClicked: {
                                        fileDialogHookExec.open();
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Delay & screenshot options")
                                Layout.alignment: Qt.AlignHCenter
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Startup delay (seconds)")
                                }

                                PlasmaComponents3.TextField {
                                    Layout.preferredWidth: controlWidth * 1.5
                                    placeholderText: "0-?"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseInt(settings.startup_delay)
                                    // Layout.fillWidth: true
                                    validator: IntValidator {
                                        bottom: 0
                                    }

                                    onAccepted: {
                                        settings.startup_delay = parseInt(text);
                                        // reset color selection
                                        settings.use_startup_delay = settings.startup_delay > 0;
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    id: startupDelayBtn
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: startupDelayPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: startupDelayPopup
                                        x: startupDelayBtn.width / 2
                                        y: startupDelayBtn.height
                                        text: i18n("Delay before doing anything\nUseful for waiting for other utilities that may change themes on boot (default is 0)")
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Wallpaper detection delay")
                                }

                                PlasmaComponents3.TextField {
                                    Layout.preferredWidth: controlWidth * 1.5
                                    placeholderText: "0-?"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseInt(settings.main_loop_delay)
                                    // Layout.fillWidth: true
                                    validator: IntValidator {
                                        bottom: 0
                                    }

                                    onAccepted: {
                                        settings.main_loop_delay = parseInt(text);
                                        // reset color selection
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    id: mainDelayBtn
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: mainDelayPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: mainDelayPopup
                                        x: mainDelayBtn.width / 2
                                        y: mainDelayBtn.height
                                        text: i18n("Main loop delay (in seconds).\nUseful for decreasing unnecessary detections or save a bit of power (default is 1)")
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Screenshot method delay")
                                }

                                PlasmaComponents3.TextField {
                                    Layout.preferredWidth: controlWidth * 1.5
                                    placeholderText: "0-?"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseInt(settings.screenshot_delay)
                                    // Layout.fillWidth: true
                                    validator: IntValidator {
                                        bottom: 0
                                    }

                                    onAccepted: {
                                        settings.screenshot_delay = parseInt(text);
                                        // reset color selection
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    id: screenshotDelayBtn
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: screenshotDelayPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: screenshotDelayPopup
                                        x: screenshotDelayBtn.width / 2
                                        y: screenshotDelayBtn.height
                                        text: i18n("Delay after taking screenshot (in seconds).\nUseful for live wallpapers that display a constant transition based on time or other circumstances, which would trigger colors generation too often (default is 900)")
                                    }
                                }
                            }
                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Manual color fetch only")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    checked: settings.manual_fetch

                                    onToggled: {
                                        settings.manual_fetch = checked;
                                        fullRepresentation.manual_fetch = checked;
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: manualFetchPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: manualFetchPopup
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("The backend won't fetch the colors in the delay times, instead, it will fetch only when the 'Fetch colors' button is pressed by the user. Useful when using dynamic wallpapers.")
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Only use screenshot method")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    checked: settings.screenshot_only_mode

                                    onToggled: {
                                        settings.screenshot_only_mode = checked;
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: screenshotModePopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: screenshotModePopup
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("Forces the backend to take screenshot of the desktop, instead of trying to get the wallpaper from Plasma.\nThis method uses more resources if the time between screenshots is too small!")
                                    }
                                }
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Single screenshot mode")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.CheckBox {
                                    checked: settings.once_after_change

                                    onToggled: {
                                        settings.once_after_change = checked;
                                    }
                                }

                                PlasmaComponents3.ToolButton {
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: pauseScreenshotDelayPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: pauseScreenshotDelayPopup
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("Only extract colors from screenshot after changing wallpaper plugin. This option makes sense for wallpaper plugins that display an animated loop that never stops. Makes the color extraction run only a single time instead of detecting every change.")
                                    }
                                }
                            }

                            Rectangle {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                                visible: fullRepresentation.showAdvanced
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Frames and outlines")
                                Layout.alignment: Qt.AlignHCenter
                                visible: fullRepresentation.showAdvanced
                            }

                            // Outline contrast
                            RowLayout {
                                visible: fullRepresentation.showAdvanced
                                PlasmaComponents3.Label {
                                    text: i18n("Contrast")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.Slider {
                                    value: settings.frame_contrast
                                    from: 0.0
                                    to: 1
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.frame_contrast = value.toFixed(2);
                                    }
                                }

                                PlasmaComponents3.TextField {
                                    Layout.preferredWidth: controlWidth
                                    placeholderText: "0-4"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseFloat(settings.frame_contrast)

                                    validator: DoubleValidator {
                                        bottom: 0
                                        top: 1
                                        decimals: 2
                                        notation: DoubleValidator.StandardNotation
                                    }

                                    onAccepted: {
                                        settings.frame_contrast = parseFloat(text);
                                    }
                                }
                            }

                            PlasmaComponents3.Label {
                                text: i18n("Values below 15% may produce visually awkward effects with some applications and color schemes.")
                                Layout.fillWidth: true
                                color: Kirigami.Theme.neutralTextColor
                                wrapMode: PlasmaComponents3.Label.WordWrap
                                font: Kirigami.Theme.smallFont
                                visible: fullRepresentation.showAdvanced && settings.frame_contrast < 0.15
                            }

                            Rectangle {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                                visible: fullRepresentation.showAdvanced
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Contrast")
                                Layout.alignment: Qt.AlignHCenter
                                visible: fullRepresentation.showAdvanced
                            }

                            RowLayout {
                                visible: fullRepresentation.showAdvanced

                                PlasmaComponents3.Slider {
                                    value: settings.contrast_level
                                    from: -1
                                    to: 1
                                    Layout.fillWidth: true
                                    onMoved: {
                                        settings.contrast_level = value.toFixed(2);
                                    }
                                }

                                PlasmaComponents3.TextField {
                                    Layout.preferredWidth: controlWidth
                                    placeholderText: "-1-1"
                                    horizontalAlignment: TextInput.AlignHCenter
                                    text: parseFloat(settings.contrast_level)

                                    validator: DoubleValidator {
                                        bottom: -1
                                        top: 1
                                        decimals: 2
                                        notation: DoubleValidator.StandardNotation
                                    }

                                    onAccepted: {
                                        settings.contrast_level = parseFloat(text);
                                    }
                                }
                            }

                            Rectangle {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Spec Version")
                                Layout.alignment: Qt.AlignHCenter
                                visible: fullRepresentation.showAdvanced
                            }

                            RowLayout {
                                PlasmaComponents3.Label {
                                    text: i18n("Version")
                                    Layout.alignment: Qt.AlignLeft
                                }

                                PlasmaComponents3.ComboBox {
                                    model: ["2021", "2025"]
                                    Layout.fillWidth: true
                                    currentIndex: indexOfValue(settings.spec_version)
                                    onActivated: index => {
                                        settings.spec_version = currentText;
                                    }

                                    // Prevent starting scrolling on collapsed combobox
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onWheel: {}
                                        onClicked: parent.popup.open()
                                    }
                                }
                                PlasmaComponents3.ToolButton {
                                    icon.name: "help-contents"

                                    hoverEnabled: true
                                    onClicked: specPopup.open()

                                    PlasmaComponents3.ToolTip {
                                        id: specPopup
                                        x: parent.width / 2
                                        y: parent.height
                                        text: i18n("The version of the material color specification to use")
                                    }
                                }
                            }

                            Rectangle {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            PlasmaExtras.Heading {
                                level: 1
                                text: i18n("Colors")
                                Layout.alignment: Qt.AlignHCenter
                                visible: fullRepresentation.showAdvanced
                            }

                            Components.ColorsPreview {
                                mdc: mainLayout.materialYouData
                            }

                            Rectangle {
                                Layout.topMargin: Kirigami.Units.mediumSpacing
                                Layout.preferredWidth: mainLayout.width
                                height: 1
                                color: dividerColor
                                opacity: dividerOpacity
                            }

                            ColumnLayout {
                                spacing: Kirigami.Units.mediumSpacing
                                opacity: 0.9
                                Layout.alignment: Qt.AlignHCenter
                                PlasmaExtras.Heading {
                                    level: 2
                                    text: i18n("About %1", "KDE Matugen Colors")
                                    Layout.alignment: Qt.AlignHCenter
                                    wrapMode: Text.WordWrap
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                PlasmaComponents3.Label {
                                    text: i18n("Widget version: %1", "0.9.0")
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                TextEdit {
                                    text: Qt.resolvedUrl(".").toString().substring(7)
                                    Layout.alignment: Qt.AlignHCenter
                                    opacity: 0.6
                                    readOnly: true
                                    wrapMode: Text.WordWrap
                                    Layout.preferredWidth: mainLayout.width
                                    horizontalAlignment: Text.AlignHCenter
                                    color: Kirigami.Theme.textColor
                                    selectedTextColor: Kirigami.Theme.highlightedTextColor
                                    selectionColor: Kirigami.Theme.highlightColor
                                }

                                PlasmaComponents3.Label {
                                    text: i18n("Service version: %1", fullRepresentation.backendVersionDisplay)
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                TextEdit {
                                    text: fullRepresentation.execPath
                                    Layout.alignment: Qt.AlignHCenter
                                    opacity: 0.6
                                    readOnly: true
                                    wrapMode: Text.WordWrap
                                    Layout.preferredWidth: mainLayout.width
                                    horizontalAlignment: Text.AlignHCenter
                                    color: Kirigami.Theme.textColor
                                    selectedTextColor: Kirigami.Theme.highlightedTextColor
                                    selectionColor: Kirigami.Theme.highlightColor
                                }

                                Components.About {
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }

                            FileDialog {
                                id: fileDialogHookExec
                                // Keeps BlackBird HUD open meanwhile
                                onVisibleChanged: root.dialogOpened(visible)
                                onAccepted: {
                                    mainLayout.settings.on_change_hook = decodeURIComponent(fileDialogHookExec.selectedFile.toString().substring(7));
                                }
                            }
                        }

                        Timer {
                            id: scrollTimer
                            interval: 20
                            repeat: false
                            onTriggered: {
                                scrollView.scrollToTop();
                            }
                        }

                        Timer {
                            id: statupTimer
                            interval: 1000
                            repeat: false

                            onTriggered: {
                                // Default colors
                                // FIXME: for some reason color_last starts with red??
                                if (settings.color_last === "" || settings.color_last === "red") {
                                    settings.color_last = "#d0265c";
                                }
                                if (settings.custom_colors_list_last === "") {
                                    settings.custom_colors_list_last = "#d0265c #74e448 #eece4f #66a3ef #532066 #297d81 #ccc1c1";
                                }

                            }
                        }

                        // Components.FadeBehavior on showAdvanced {
                        //     duration: 250
                        // }
                    }
                }
            }

            RowLayout {
                // anchors.fill: parent
                Layout.alignment: Qt.AlignHCenter
                visible: fullRepresentation.showAdvanced
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                PlasmaComponents3.ToolButton {
                    // Layout.alignment: Qt.AlignHCenter
                    text: i18n("Hide advanced settings")
                    icon.name: 'configure'
                    checked: fullRepresentation.showAdvanced
                    onClicked: {
                        fullRepresentation.showAdvanced = !fullRepresentation.showAdvanced;
                    }
                }
            }
        }
    }
}
