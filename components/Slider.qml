import QtQuick
import qs.config
import "wheel-pass.js" as WheelPass

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1

    property real warnAbove: 1

    property real step: 0.05

    property bool dimmed: false

    property var litOverride: null

    property color hue: "transparent"

    signal moved(real value)

    Accessible.ignored: true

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

    readonly property bool keyable: root.enabled
    readonly property string adjusts: "horizontal"

    function adjust(steps: int): void {
        root.ask(root.value + steps * root.step);
    }

    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / Math.max(0.0001, to - from)))
    readonly property bool active: pointer.pressed || pointer.containsMouse
    readonly property bool held: pointer.pressed

    readonly property color lit: root.dimmed ? Appearance.colour.textFaint : root.value > root.warnAbove ? (root.litOverride === null ? Appearance.colour.accent : root.litOverride) : root.hue.a > 0 ? Appearance.huedOr(root.hue, Appearance.colour.text) : Appearance.colour.text

    readonly property real rail: Appearance.sizes.sliderHeight

    readonly property real beadSize: root.enabled ? rail * 2.2 : 0
    readonly property real travel: Math.max(1, width - beadSize)
    readonly property real beadCentre: beadSize / 2 + root.shown * travel

    readonly property real detent: beadSize / 2

    function snap(v: real): real {
        if (root.warnAbove <= root.from || root.warnAbove >= root.to)
            return v;
        const perPixel = (root.to - root.from) / root.travel;
        return Math.abs(v - root.warnAbove) < root.detent * perPixel ? root.warnAbove : v;
    }

    property real dragged: 0
    readonly property real shown: pointer.pressed ? root.dragged : glide.value

    implicitHeight: Math.max(rail, beadSize * 1.35)
    implicitWidth: Appearance.sizes.menuWidth / 2

    function ask(v: real): void {
        const wanted = root.snap(Math.max(root.from, Math.min(root.to, v)));
        const f = (wanted - root.from) / Math.max(0.0001, root.to - root.from);
        root.dragged = f;
        glide.value = f;
        root.moved(wanted);
    }

    Follow {
        id: glide

        target: root.fraction
        speed: Appearance.animation.trackSpeed
        epsilon: 0.001
    }

    SquircleRect {
        anchors.verticalCenter: parent.verticalCenter

        width: parent.width
        height: root.rail
        pill: "place"
        color: Appearance.colour.fill

        SquircleRect {
            width: root.beadCentre
            height: parent.height
            pill: "place"
            color: root.lit
            opacity: Appearance.opacity.trail
        }

        SquircleRect {
            visible: root.warnAbove > root.from && root.warnAbove < root.to
            x: root.beadSize / 2 + ((root.warnAbove - root.from) / Math.max(0.0001, root.to - root.from)) * root.travel - width / 2
            width: Math.max(2, Math.round(root.rail / 3))
            height: parent.height
            pill: "object"
            color: Appearance.colour.accentText
            opacity: Appearance.opacity.trail
        }
    }

    SquircleRect {
        visible: root.enabled

        x: root.beadCentre - width / 2
        y: (root.height - height) / 2
        width: root.beadSize
        height: width
        pill: "object"
        color: root.lit

        scale: swell.value

        FocusMark {
            shown: root.activeFocus
            pill: "object"
        }

        Follow {
            id: swell

            target: pointer.pressed ? Appearance.press.lift : root.active ? Appearance.press.grab : 1
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent

        anchors.topMargin: -Math.max(0, (Appearance.sizes.minTarget - root.height) / 2)
        anchors.bottomMargin: anchors.topMargin
        anchors.leftMargin: -Appearance.padding.small
        anchors.rightMargin: anchors.leftMargin
        hoverEnabled: true

        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        function report(mx: real): void {
            const f = (pointer.mapToItem(root, mx, 0).x - root.beadSize / 2) / root.travel;
            const clamped = Math.max(0, Math.min(1, f));
            root.ask(root.from + clamped * (root.to - root.from));
        }

        onPressed: mouse => report(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                report(mouse.x);
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y === 0 || WheelPass.passes(root, root.activeFocus, pointer.pressed)) {
                wheel.accepted = false;
                return;
            }
            const notches = wheel.angleDelta.y / 120;
            root.ask(root.value + notches * root.step);
        }
    }
}
