pragma ComponentBehavior: Bound

import QtQuick
import qs.components

Item {
    id: root

    property string sound: "soft"
    property color ink: "transparent"
    property real loud: 1

    readonly property var shapes: ({
            soft: [0.79, 0.63, 0.46, 0.33, 1, 0.72, 0.53, 0.38, 0.27, 0.15, 0.11, 0.08, 0.06, 0.04],
            clear: [0.74, 0.59, 0.4, 1, 0.73, 0.54, 0.37, 0.26, 0.2, 0.15, 0.11, 0.06, 0.05, 0.03],
            wood: [0.94, 0.37, 0.15, 0.06, 1, 0.37, 0.15, 0.06, 0.03, 0.01, 0, 0, 0, 0]
        })
    readonly property var shape: root.shapes[root.sound] ?? root.shapes.soft
    readonly property real pitch: root.width / root.shape.length

    Repeater {
        model: root.shape

        delegate: SquircleRect {
            required property real modelData
            required property int index

            x: index * root.pitch + (root.pitch - width) / 2
            y: (root.height - height) / 2
            width: Math.min(6, root.pitch * 0.55)
            height: Math.max(3, root.height * modelData * (0.25 + 0.75 * root.loud))
            pill: "place"
            color: root.ink
        }
    }
}
