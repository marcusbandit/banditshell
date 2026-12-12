import QtQuick
import qs.config

Item {
    id: root

    property color tint: Appearance.colour.text
    property real share: 0
    property real pace: -1
    property string note: ""
    property bool hovered: false
    property int segments: 0

    readonly property real mark: Math.max(0, Math.min(root.width - 2, Math.round(root.width * root.pace) - 1))

    height: 4

    Follow {
        id: level

        target: Math.max(0, Math.min(1, root.share))
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        pill: "object"
        color: Appearance.colour.fill
    }

    SquircleRect {
        width: level.value > 0 ? Math.max(root.height, root.width * level.value) : 0
        height: root.height
        pill: "object"
        color: Qt.alpha(root.tint, 0.85)
    }

    Repeater {
        model: root.segments > 1 ? root.segments - 1 : 0

        delegate: Rectangle {
            required property int index

            x: Math.round(root.width * (index + 1) / root.segments) - 1
            width: 2
            height: root.height
            color: Appearance.colour.surfaceSolid
            opacity: 0.85
            visible: root.width > 0 && !(root.pace >= 0 && root.pace <= 1 && Math.abs(x - root.mark) <= 2)
        }
    }

    Rectangle {
        visible: root.pace >= 0 && root.pace <= 1
        x: root.mark
        y: -2
        width: 2
        height: root.height + 4
        color: Appearance.colour.text
    }

    FloatingTooltip {
        text: root.note
        shown: root.hovered
    }
}
