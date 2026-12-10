import QtCore

// What BlackBird HUD remembers by itself, kept out of the widget's settings: the settings window saves
// every setting it knows, so one left open would put old values back.
Settings {
    // { plugin: [ids of the system trays BlackBird HUD turned it off in] }
    property string trayState: "{}"
}
