import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Column {
    id: root

    property color ink: Appearance.colour.text
    property real room: 300
    property real most: 20
    property real small: Appearance.font.size.small

    readonly property var icons: ["chat", "music_note", "cloud", "mail", "headphones", "sports_esports", "folder", "photo_camera", "key", "terminal", "bolt", "forum"]
    readonly property var paints: [Appearance.hue.ansi.blue, Appearance.hue.ansi.green, Appearance.hue.ansi.cyan, Appearance.hue.ansi.yellow, Appearance.hue.ansi.magenta, Appearance.hue.ansi.red]
    readonly property int count: SettingsState.v("trayMax")
    readonly property real pitch: Math.min(root.most * 1.35, root.room / (root.count + 1))

    visible: SettingsState.v("tray")

    Repeater {
        model: root.count

        delegate: Item {
            id: slot

            required property int index

            anchors.horizontalCenter: parent.horizontalCenter
            width: root.pitch
            height: root.pitch

            Icon {
                anchors.centerIn: parent
                name: root.icons[slot.index % root.icons.length]
                fill: 1
                size: Math.min(root.most, root.pitch * 0.9)
                color: SettingsState.v("iconMode") === "colour" ? root.paints[slot.index % root.paints.length] : Qt.alpha(root.ink, 0.7)
            }
        }
    }

    StyledText {
        Accessible.ignored: true
        anchors.horizontalCenter: parent.horizontalCenter
        height: root.pitch
        verticalAlignment: Text.AlignVCenter
        text: "+2"
        font.pixelSize: root.small
        color: Qt.alpha(root.ink, 0.6)
    }
}
