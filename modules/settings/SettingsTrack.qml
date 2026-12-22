import QtQuick
import qs.config
import qs.components
import "../../components/wheel-pass.js" as WheelPass

Item {
    id: root

    Accessible.ignored: true

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 1
    property real wheelStep: root.step
    property real warnAbove: root.to
    property color hue: SettingsLook.hue

    signal moved(real value)

    readonly property bool keyable: root.enabled
    readonly property string adjusts: "horizontal"
    readonly property alias held: pointer.pressed

    readonly property real span: Math.max(0.0001, root.to - root.from)
    readonly property real fraction: Math.max(0, Math.min(1, (root.value - root.from) / root.span))
    readonly property real thumb: 20
    readonly property real travel: Math.max(1, root.width - root.thumb)
    readonly property bool marked: root.warnAbove > root.from && root.warnAbove < root.to

    property real pulled: 0
    readonly property real shown: pointer.pressed ? root.pulled : glide.value
    readonly property real at: root.thumb / 2 + root.shown * root.travel

    function adjust(steps: int): void {
        root.ask(root.value + steps * root.step);
    }

    function ask(wanted: real): void {
        let v = Math.max(root.from, Math.min(root.to, wanted));
        if (root.marked && Math.abs(v - root.warnAbove) < 8 * root.span / root.travel)
            v = root.warnAbove;
        root.pulled = (v - root.from) / root.span;
        glide.value = root.pulled;
        const s = root.step > 0 ? root.step : 0.01;
        const snapped = Math.round((v - root.from) / s) * s + root.from;
        root.moved(Math.max(root.from, Math.min(root.to, +snapped.toFixed(4))));
    }

    implicitWidth: 180
    implicitHeight: 32

    Item {
        id: treeSlider

        property real value: 0
        readonly property real from: root.from
        readonly property real to: root.to
        readonly property real stepSize: root.step

        anchors.fill: parent

        Accessible.role: Accessible.Slider
        Accessible.name: root.Accessible.name
        Accessible.focusable: root.keyable
        Accessible.onIncreaseAction: treeSlider.adjust(1)
        Accessible.onDecreaseAction: treeSlider.adjust(-1)

        function adjust(steps: int): void {
            if (root.enabled)
                root.adjust(steps);
        }

        onValueChanged: if (root.enabled && Math.abs(treeSlider.value - root.value) > 0.0001) {
            root.ask(treeSlider.value);
            treeSlider.value = root.value;
        }

        Binding on value {
            value: root.value
        }
    }

    Follow {
        id: glide

        target: root.fraction
        speed: Appearance.animation.trackSpeed
        epsilon: 0.001
        startsAtTarget: true
    }

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        x: root.at
        width: Math.max(0, root.width - x)
        height: 6
        anchors.verticalCenter: parent.verticalCenter
        pill: "object"
        color: Appearance.colour.fillStrong
    }

    SquircleRect {
        width: root.at
        height: 6
        anchors.verticalCenter: parent.verticalCenter
        pill: "object"
        color: root.hue
    }

    SquircleRect {
        visible: root.marked
        x: root.thumb / 2 + (root.warnAbove - root.from) / root.span * root.travel - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: 16
        pill: "object"
        color: Appearance.colour.textDim
    }

    SquircleRect {
        x: root.at - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.thumb
        height: width
        scale: grip.value
        pill: "object"
        color: root.hue
    }

    Follow {
        id: grip

        epsilon: Appearance.animation.fadeEpsilon
        target: pointer.pressed ? 1.2 : pointer.containsMouse ? 1.1 : 1
        startsAtTarget: true
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function pull(x: real): void {
            root.ask(root.from + Math.max(0, Math.min(1, (x - root.thumb / 2) / root.travel)) * root.span);
        }

        onPressed: mouse => pull(mouse.x)
        onPositionChanged: mouse => {
            if (pointer.pressed)
                pull(mouse.x);
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y === 0 || WheelPass.passes(root, root.activeFocus, pointer.pressed)) {
                wheel.accepted = false;
                return;
            }
            root.ask(root.value + wheel.angleDelta.y / 120 * root.wheelStep);
        }
    }
}
