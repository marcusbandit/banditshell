pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string words: ""
    property bool detached: false
    property real textSize: Appearance.font.size.normal

    height: bubble.height

    SquircleRect {
        id: bubble

        anchors.right: parent.right
        width: line.used + Appearance.padding.normal * 2
        height: line.height + Appearance.padding.normal * 1.25
        radius: Appearance.rounding.large * 1.2
        cornerPower: 4.2
        topRightRadius: Appearance.rounding.small
        color: Appearance.colour.fillStronger

        DiabloMessage {
            id: line

            x: Appearance.padding.normal
            y: Appearance.padding.normal * 0.625
            room: root.width * 0.84
            detached: root.detached
            textSize: root.textSize
            message: ({
                    mine: true,
                    text: root.words
                })
        }
    }
}
