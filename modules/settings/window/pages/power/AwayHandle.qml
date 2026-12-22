import QtQuick
import qs.config
import qs.components
import "away.js" as Away

Item {
    id: root

    property int minutes: 0
    property var times: ({})
    property string text: ""
    property real thumb: 24
    property var grabbed: null

    signal put(var from, int minutes)

    readonly property bool keyable: root.enabled
    readonly property string adjusts: "horizontal"
    readonly property real travel: root.width - root.thumb
    readonly property bool set: root.minutes > 0
    readonly property real at: glide.value * root.travel

    function adjust(by: int): void {
        root.put(root.times, Away.stepped(root.minutes, by));
    }

    Accessible.role: Accessible.Slider
    Accessible.focusable: root.keyable
    Accessible.onIncreaseAction: root.adjust(1)
    Accessible.onDecreaseAction: root.adjust(-1)

    Follow {
        id: glide

        target: Away.shareOf(root.minutes)
        speed: Appearance.animation.trackSpeed
        epsilon: 0.001
        startsAtTarget: true
    }

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        x: root.at
        y: 6
        width: root.width - x
        height: root.height - 12
        radius: Appearance.rounding.small
        color: Appearance.colour.fillStronger
        visible: glide.value < 1
    }

    SquircleRect {
        x: root.at
        width: root.thumb
        height: root.height
        radius: Appearance.rounding.small
        color: root.set ? Appearance.colour.chosen : Appearance.colour.fillStronger
        scale: grip.value

        SquircleRect {
            anchors.centerIn: parent
            width: 2
            height: 14
            pill: "object"
            color: root.set ? Appearance.colour.surfaceSolid : Appearance.colour.textDim
        }
    }

    Follow {
        id: grip

        target: hand.pressed ? 1.1 : 1
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    StyledText {
        readonly property bool inside: root.width - root.at - root.thumb > implicitWidth + 24

        Accessible.ignored: true
        x: inside ? root.at + root.thumb + 12 : root.at - implicitWidth - 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        font.weight: Font.DemiBold
        color: root.set ? Appearance.colour.text : Appearance.colour.textDim
    }

    MouseArea {
        id: hand

        function pull(x: real): void {
            const next = Away.stopAt((x - root.thumb / 2) / root.travel);
            if (next !== root.minutes)
                root.put(root.grabbed ?? root.times, next);
        }

        anchors.fill: parent
        enabled: root.enabled
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => {
            root.grabbed = root.times;
            hand.pull(mouse.x);
        }
        onPositionChanged: mouse => hand.pull(mouse.x)
        onReleased: root.grabbed = null
        onCanceled: root.grabbed = null
    }
}
