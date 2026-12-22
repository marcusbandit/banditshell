import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SquircleRect {
    id: root

    property string icon: ""
    property string text: ""
    property color ink: Appearance.colour.text
    property bool on: true
    property bool loud: false
    property color hue: Appearance.colour.surfaceSolid
    property real room: 1000

    width: Math.min(root.room, line.x * 2 + mark.width + line.spacing + words.implicitWidth)
    height: 40
    radius: Appearance.rounding.normal
    color: root.loud ? root.ink : Qt.alpha(root.ink, root.on ? 0.14 : 0.05)

    readonly property color said: root.loud ? root.hue : root.ink

    Row {
        id: line

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        opacity: root.on || root.loud ? 1 : 0.6

        Icon {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            fill: root.on ? 1 : 0
            size: 20
            color: root.said
        }

        StyledText {
            id: words

            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.room - 24 - mark.width - 8)
            text: root.text
            elide: Text.ElideRight
            font.weight: Font.DemiBold
            color: root.said
        }
    }
}
