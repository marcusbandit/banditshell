import QtQuick
import qs.config
import qs.components
import qs.services

SquircleRect {
    id: root

    property string name: ""
    property bool offline: false
    property color worn: Appearance.colour.text
    property bool joinedAbove: false
    property bool joinedBelow: false
    default property alias content: body.data

    readonly property real round: Appearance.rounding.large * 1.2
    readonly property real seam: Appearance.rounding.small
    readonly property real room: body.width

    height: body.y + body.height + Appearance.padding.card
    topLeftRadius: root.seam
    topRightRadius: root.joinedAbove ? root.seam : root.round
    bottomLeftRadius: lower.value
    bottomRightRadius: lower.value
    cornerPower: 4.2
    color: Appearance.withAlpha(Appearance.blend(Appearance.colour.surfaceSolid, root.worn, 0.09), 0.92)

    Follow {
        id: lower

        speed: Appearance.animation.revealSpeed
        target: root.joinedBelow ? root.seam : root.round
        startsAtTarget: true
    }

    Row {
        id: heading

        visible: !root.joinedAbove
        x: Appearance.padding.card
        y: Appearance.padding.card
        spacing: Appearance.padding.small

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.name.toUpperCase()
            font.family: Diablo.family
            font.pixelSize: Appearance.font.size.small
            font.letterSpacing: 0.8
            color: Appearance.blend(Appearance.colour.textDim, root.worn, 0.7)
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.offline
            text: "offline"
            font.family: Diablo.family
            font.pixelSize: Appearance.font.size.small
            color: Appearance.colour.textFaint
        }
    }

    Column {
        id: body

        x: Appearance.padding.card
        y: root.joinedAbove ? Appearance.padding.card : heading.y + heading.height + Appearance.padding.small
        width: root.width - Appearance.padding.card * 2
        spacing: Appearance.padding.small
    }
}
