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
    property real overuse: 0

    readonly property int fullOverDays: Math.max(0, Math.ceil(overLevel.value) - 1)
    readonly property real overDay: Math.max(0, overLevel.value - root.fullOverDays)
    readonly property real overWidth: root.overDay > 0 ? Math.min(root.width, Math.max(root.height, root.width * root.overDay)) : 0
    readonly property real mark: Math.max(0, Math.min(root.width - 2, Math.round(root.width * root.pace) - 1))

    height: 4

    function overTone(level: int): color {
        const tones = Appearance.colour.overuse;
        return tones[Math.max(1, Math.min(tones.length, level)) - 1];
    }

    Follow {
        id: level

        target: Math.max(0, Math.min(1, root.share))
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    Follow {
        id: overLevel

        target: Math.max(0, root.overuse)
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        pill: "object"
        color: root.fullOverDays > 0 ? root.overTone(root.fullOverDays) : Appearance.colour.fill
    }

    SquircleRect {
        visible: root.overDay === 0
        width: level.value > 0 ? Math.max(root.height, root.width * level.value) : 0
        height: root.height
        pill: "object"
        color: Qt.alpha(root.tint, 0.85)
    }

    SquircleRect {
        visible: root.overWidth > 0
        x: root.width - width
        width: root.overWidth
        height: root.height
        pill: "object"
        color: root.overTone(root.fullOverDays + 1)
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
