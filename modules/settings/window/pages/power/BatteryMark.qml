import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window

PageControl {
    id: root

    property real inset: 0
    property real span: 0
    property real reach: 0

    readonly property real at: root.inset + root.span * glide.value / 100

    headed: false
    width: parent.width
    height: root.reach + 48

    function put(value: real): void {
        const step = root.row.step ?? 1;
        root.set(Math.max(root.row.min, Math.min(root.row.max, Math.round(value / step) * step)));
    }

    Follow {
        id: glide

        target: Number(root.value) || 0
        speed: Appearance.animation.trackSpeed
        startsAtTarget: true
    }

    Item {
        id: line

        readonly property bool keyable: true
        readonly property string adjusts: "horizontal"

        function adjust(by: int): void {
            root.put(root.value + by * (root.row.step ?? 1));
        }

        Accessible.role: Accessible.Slider
        Accessible.name: root.label
        Accessible.description: root.said
        Accessible.focusable: true
        Accessible.onIncreaseAction: line.adjust(1)
        Accessible.onDecreaseAction: line.adjust(-1)

        x: root.at - width / 2
        width: 20
        height: root.reach + 20

        FocusMark {
            shown: line.activeFocus
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 5
            height: root.reach
            radius: 0
            color: Appearance.colour.surfaceSolid
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 3
            height: root.reach + 6
            radius: 0
            color: Appearance.colour.textDim
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.reach
            width: 20
            height: 20
            pill: "object"
            color: Appearance.colour.chosen
            scale: hand.pressed ? 1.1 : 1
        }

        MouseArea {
            id: hand

            anchors.fill: parent
            anchors.margins: -6
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: mouse => root.put((hand.mapToItem(root, mouse.x, 0).x - root.inset) / root.span * 100)
        }
    }

    StyledText {
        Accessible.ignored: true
        x: Math.max(0, Math.min(root.width - width, root.at - width / 2))
        y: root.reach + 26
        text: root.said
    }
}
