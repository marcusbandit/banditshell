import QtQuick
import qs.config

Item {
    id: root

    required property Flickable flick

    readonly property real span: Math.max(1, root.flick.contentHeight)
    readonly property real travel: Math.max(0, root.flick.contentHeight - root.flick.height)
    readonly property real thumbHeight: Math.max(Appearance.sizes.minTarget, root.height * Math.min(1, root.flick.height / root.span))
    readonly property real room: Math.max(1, root.height - root.thumbHeight)

    signal grabbed
    signal released

    implicitWidth: Appearance.padding.normal
    visible: root.travel > 1

    function moveTo(y: real): void {
        root.flick.cancelFlick();
        root.flick.contentY = root.flick.originY + Math.max(0, Math.min(1, y / root.room)) * root.travel;
    }

    Follow {
        id: thickness

        target: root.width * (drag.containsMouse || drag.pressed ? 0.75 : 0.5)
        startsAtTarget: true
    }

    SquircleRect {
        id: thumb

        anchors.right: parent.right
        y: root.travel > 0 ? Math.max(0, Math.min(1, (root.flick.contentY - root.flick.originY) / root.travel)) * root.room : 0
        width: Math.round(thickness.value)
        height: root.thumbHeight
        pill: "object"
        color: drag.pressed ? Appearance.colour.textDim : drag.containsMouse ? Appearance.colour.textFaint : Appearance.colour.fillStronger
    }

    MouseArea {
        id: drag

        Accessible.ignored: true

        property real grip: 0

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: mouse => {
            drag.grip = mouse.y >= thumb.y && mouse.y <= thumb.y + thumb.height ? mouse.y - thumb.y : thumb.height / 2;
            root.grabbed();
            root.moveTo(mouse.y - drag.grip);
        }
        onPositionChanged: mouse => {
            if (drag.pressed)
                root.moveTo(mouse.y - drag.grip);
        }
        onReleased: root.released()
        onCanceled: root.released()
    }
}
