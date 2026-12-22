import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property real speed: 0
    property real applied: 0
    property bool taps: false
    property var seen: null

    readonly property real gain: Math.max(0.05, 1 + root.speed) / Math.max(0.05, 1 + root.applied)

    Accessible.ignored: true

    height: 150
    clip: true

    function go(x: real, y: real): void {
        if (root.seen) {
            dot.x = Math.max(0, Math.min(root.width - dot.width, dot.x + (x - root.seen.x) * root.gain));
            dot.y = Math.max(0, Math.min(root.height - dot.height, dot.y + (y - root.seen.y) * root.gain));
        }
        root.seen = {
            x,
            y
        };
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        rim: 1
    }

    SquircleRect {
        id: ring

        property real cx: 0
        property real cy: 0

        x: ring.cx - width / 2
        y: ring.cy - height / 2
        width: 20 + 60 * spread.value
        height: width
        pill: "object"
        stroke: Qt.alpha(Appearance.colour.text, 0.6 * (1 - spread.value))
        strokeWidth: 2
        visible: !spread.settled

        Follow {
            id: spread

            target: 1
            value: 1
            speed: Appearance.animation.settleSpeed
            epsilon: 0.01
        }
    }

    Icon {
        id: dot

        x: (root.width - width) / 2
        y: (root.height - height) / 2
        name: "arrow_selector_tool"
        fill: 1
        size: 28
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.BlankCursor
        onEntered: root.seen = null
        onExited: root.seen = null
        onPositionChanged: mouse => root.go(mouse.x, mouse.y)
        onClicked: {
            ring.cx = dot.x + 6;
            ring.cy = dot.y + 4;
            spread.value = 0;
        }
    }
}
