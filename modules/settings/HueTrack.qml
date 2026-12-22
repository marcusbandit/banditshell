import QtQuick
import qs.config
import qs.components
import "../../config/scheme.js" as Scheme
import "../../components/wheel-pass.js" as WheelPass

Item {
    id: root

    required property string colour

    signal moved(string colour)

    readonly property bool keyable: root.enabled
    readonly property string adjusts: "horizontal"
    readonly property var parts: Scheme.toLch(root.colour)
    readonly property real chroma: Math.max(0.06, root.parts.c)
    readonly property real thumb: 24
    readonly property real travel: Math.max(1, root.width - root.thumb)
    property real held: 0

    readonly property real turn: pointer.pressed ? root.held : ((root.parts.h / (2 * Math.PI)) % 1 + 1) % 1

    function tinted(turn: real): string {
        return Scheme.fromLch(root.parts.l, root.chroma, turn * 2 * Math.PI);
    }

    function ask(turn: real): void {
        root.held = Math.max(0, Math.min(0.999, turn));
        root.moved(root.tinted(root.held).toUpperCase());
    }

    function adjust(steps: int): void {
        root.ask(root.turn + steps / 72);
    }

    Accessible.role: Accessible.Slider
    Accessible.focusable: root.keyable
    Accessible.onIncreaseAction: root.adjust(1)
    Accessible.onDecreaseAction: root.adjust(-1)

    implicitWidth: 180
    implicitHeight: 32

    FocusMark {
        shown: root.activeFocus
    }

    Row {
        id: strip

        readonly property int count: Math.max(1, Math.floor(root.width / 6))

        spacing: -1

        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: strip.count

            delegate: SquircleRect {
                required property int index

                width: root.width / strip.count + (index < strip.count - 1 ? 1 : 0)
                height: 12
                radius: 0
                topLeftRadius: index === 0 ? 6 : 0
                bottomLeftRadius: topLeftRadius
                topRightRadius: index === strip.count - 1 ? 6 : 0
                bottomRightRadius: topRightRadius
                color: root.tinted((index + 0.5) / strip.count)
            }
        }
    }

    SquircleRect {
        x: root.turn * root.travel
        anchors.verticalCenter: parent.verticalCenter
        width: root.thumb
        height: width
        pill: "object"
        color: root.colour
        stroke: Appearance.colour.text
        strokeWidth: 3
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function pull(x: real): void {
            root.ask((x - root.thumb / 2) / root.travel);
        }

        onPressed: mouse => pull(mouse.x)
        onPositionChanged: mouse => pull(mouse.x)
        onWheel: wheel => {
            if (wheel.angleDelta.y === 0 || WheelPass.passes(root, root.activeFocus, pointer.pressed)) {
                wheel.accepted = false;
                return;
            }
            root.adjust(wheel.angleDelta.y / 120);
        }
    }
}
