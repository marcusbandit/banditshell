pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property int count: 3
    property int most: 8

    signal picked(int count)

    readonly property int across: Math.ceil(root.most / 2)
    readonly property real gap: 6
    readonly property real cellWidth: (root.width + root.gap) / root.across
    readonly property real cellHeight: (root.height + root.gap) / 2

    height: 72

    Repeater {
        model: root.most

        delegate: SquircleRect {
            id: card

            required property int index

            x: card.index % root.across * root.cellWidth
            y: Math.floor(card.index / root.across) * root.cellHeight
            width: root.cellWidth - root.gap
            height: root.cellHeight - root.gap
            radius: 6
            color: Appearance.blend(Appearance.colour.fillStrong, Appearance.colour.chosen, lit.value)

            Follow {
                id: lit

                target: card.index < root.count ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.picked(Math.max(1, Math.min(root.most, Math.floor(mouse.y / root.cellHeight) * root.across + Math.ceil(mouse.x / root.cellWidth))))
    }
}
