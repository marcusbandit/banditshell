pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property bool whole: false
    property bool broken: false
    property bool moving: false
    property int strength: 4

    readonly property int beads: Math.max(3, Math.floor((root.width + 6) / 12))
    readonly property real step: (root.width - 6) / Math.max(1, root.beads - 1)
    property int at: 0

    height: 14

    Timer {
        interval: 140
        repeat: true
        running: root.moving && root.visible && !Appearance.lessMotion
        onTriggered: root.at = (root.at + 1) % root.beads
    }

    Repeater {
        model: root.beads

        delegate: SquircleRect {
            id: bead

            required property int index

            readonly property bool gap: root.broken && Math.abs(bead.index - (root.beads - 1) / 2) < 1.1
            readonly property bool lit: root.moving ? bead.index === root.at : root.whole

            x: bead.index * root.step
            y: (root.height - height) / 2
            width: root.whole ? 6 : 5
            height: root.whole ? 4 + root.strength * 1.5 : 5
            pill: "object"
            visible: !bead.gap
            color: root.broken ? Appearance.colour.textDim : bead.lit ? Appearance.colour.text : Appearance.colour.fillStronger
        }
    }

    Icon {
        anchors.centerIn: parent
        visible: root.broken
        name: "close"
        size: 22
        color: Appearance.colour.alarm
    }
}
