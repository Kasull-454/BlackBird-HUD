import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// Your profile picture and name, next to the header's buttons. Click to open the Users
// settings, where you change them.
PC3.ToolButton {
    id: button

    property int avatarSize: Kirigami.Units.iconSizes.medium
    // Space between the picture and the name
    property int gap: Kirigami.Units.smallSpacing
    property bool thin: false

    readonly property string name: kuser.fullName || kuser.loginName

    flat: true
    text: name
    topPadding: thin ? Math.round(Kirigami.Units.smallSpacing / 2) : undefined
    bottomPadding: thin ? Math.round(Kirigami.Units.smallSpacing / 2) : undefined
    onClicked: root.openKcm("kcm_users")

    Accessible.name: name
    Accessible.description: i18n("Users settings")

    PC3.ToolTip.text: i18n("Users settings")
    PC3.ToolTip.visible: hovered
    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

    KCoreAddons.KUser {
        id: kuser
    }

    contentItem: RowLayout {
        spacing: button.gap

        Kirigami.Avatar {
            Layout.preferredWidth: button.avatarSize
            Layout.preferredHeight: button.avatarSize
            source: String(kuser.faceIconUrl)
            name: button.name
        }
        PC3.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 10
            text: button.name
            // One and a half times the normal text
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.5
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }
}
