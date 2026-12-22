import QtQuick
import qs.config
import qs.components
import qs.services
import "../../components/cover.js" as Cover

Item {
    id: root

    required property string path
    required property string screen
    required property real screenAspect
    property bool open: false

    readonly property real aspect: Wallpaper.aspectOf(root.path) || root.screenAspect
    readonly property point focusPoint: Wallpaper.focusOn(root.screen, root.path)
    readonly property var box: Cover.boxed(root.aspect, root.screenAspect, picture.width, picture.height)
    readonly property real pad: Appearance.padding.normal

    function aim(x: real, y: real): void {
        const at = Cover.focusAt(x, y, root.box, picture.width, picture.height);
        Wallpaper.aim(root.screen, root.path, at.x, at.y);
    }

    function nudge(dx: int, dy: int): void {
        const step = picture.height * 0.02;
        root.aim(frame.x + frame.width / 2 + dx * step, frame.y + frame.height / 2 + dy * step);
        Wallpaper.keepAim();
    }

    visible: shown.value > 0.001
    opacity: shown.value

    Follow {
        id: shown

        target: root.open ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
    }

    GlassPanel {
        anchors.centerIn: parent
        width: picture.width + root.pad * 2
        height: picture.height + root.pad * 2

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            onWheel: wheel => wheel.accepted = true
        }
    }

    Item {
        id: picture

        Accessible.role: Accessible.Graphic
        Accessible.name: "Crop area"

        anchors.centerIn: parent
        width: Math.round(Math.min(root.width - root.pad * 2, (root.height - root.pad * 2) * root.aspect))
        height: Math.round(picture.width / root.aspect)

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: "black"
        }

        SquircleImage {
            anchors.fill: parent
            source: root.visible ? Wallpaper.faceOf(root.path) : ""
            opacity: 0.5
        }

        SquircleImage {
            id: frame

            x: (picture.width - frame.width) * root.focusPoint.x
            y: (picture.height - frame.height) * root.focusPoint.y
            width: root.box.width
            height: root.box.height
            radius: Appearance.rounding.small
            source: root.visible ? Wallpaper.faceOf(root.path) : ""
            focusPoint: root.focusPoint
            decodeWidth: picture.width
            decodeHeight: picture.height

            SquircleRect {
                anchors.fill: parent
                radius: frame.radius
                stroke: Appearance.colour.chosen
                strokeWidth: Appearance.stroke.ring
            }
        }

        MouseArea {
            id: drag

            Accessible.ignored: true

            property real gripX: 0
            property real gripY: 0

            anchors.fill: parent
            enabled: root.open
            preventStealing: true
            cursorShape: drag.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            onPressed: mouse => {
                const held = mouse.x >= frame.x && mouse.x < frame.x + frame.width && mouse.y >= frame.y && mouse.y < frame.y + frame.height;
                drag.gripX = held ? frame.x + frame.width / 2 - mouse.x : 0;
                drag.gripY = held ? frame.y + frame.height / 2 - mouse.y : 0;
                root.aim(mouse.x + drag.gripX, mouse.y + drag.gripY);
            }
            onPositionChanged: mouse => root.aim(mouse.x + drag.gripX, mouse.y + drag.gripY)
            onReleased: Wallpaper.keepAim()
            onCanceled: Wallpaper.keepAim()
        }
    }
}
