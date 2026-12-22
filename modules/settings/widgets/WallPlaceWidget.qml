import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.scenes
import "../../../components/cover.js" as Cover

SettingsTile {
    id: root

    property var row: ({})

    readonly property string screen: Settings.screenName
    readonly property string path: Wallpaper.currentOn(root.screen)
    readonly property real screenAspect: Wallpaper.screenAspect(root.screen) || 16 / 9
    readonly property real aspect: Wallpaper.aspectOf(root.path) || root.screenAspect
    readonly property point focusPoint: Wallpaper.focusOn(root.screen, root.path)
    readonly property var box: Cover.boxed(root.aspect, root.screenAspect, whole.width, whole.height)
    readonly property bool keyable: true
    readonly property string adjusts: root.aspect > root.screenAspect ? "horizontal" : "vertical"

    Accessible.role: Accessible.Slider
    Accessible.name: "Position"
    Accessible.focusable: true

    width: parent ? parent.width : 0
    implicitHeight: whole.height + 40
    height: implicitHeight
    color: Appearance.colour.fill
    rim: 0.7

    function aim(x: real, y: real): void {
        const at = Cover.focusAt(x, y, root.box, whole.width, whole.height);
        Wallpaper.aim(root.screen, root.path, at.x, at.y);
    }

    function adjust(steps: int): void {
        root.aim(frame.x + frame.width / 2 + steps * whole.width * 0.02, frame.y + frame.height / 2 + steps * whole.height * 0.02);
        Wallpaper.keepAim();
    }

    FocusMark {
        shown: root.activeFocus
    }

    Item {
        id: whole

        anchors.centerIn: parent
        width: Math.min(root.width - 40, 300 * root.aspect)
        height: width / root.aspect

        SquircleImage {
            anchors.fill: parent
            radius: Appearance.rounding.normal - 4
            source: Wallpaper.faceOf(root.path)
        }

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal - 4
            color: Qt.alpha(Appearance.colour.surfaceSolid, 0.7)
        }

        SquircleImage {
            id: frame

            x: (whole.width - width) * root.focusPoint.x
            y: (whole.height - height) * root.focusPoint.y
            width: root.box.width
            height: root.box.height
            radius: Appearance.rounding.small
            source: Wallpaper.faceOf(root.path)
            focusPoint: root.focusPoint
            decodeWidth: whole.width
            decodeHeight: whole.height

            SquircleRect {
                anchors.fill: parent
                radius: frame.radius
                stroke: Appearance.colour.chosen
                strokeWidth: 2
            }

            SquircleRect {
                anchors.centerIn: parent
                width: 44
                height: 44
                pill: "object"
                color: Qt.alpha(Appearance.colour.surfaceSolid, 0.8)
                rim: 1

                Icon {
                    anchors.centerIn: parent
                    name: "drag_pan"
                    size: SettingsLook.glyph
                    color: Appearance.colour.text
                }
            }
        }

        MouseArea {
            id: drag

            property real gripX: 0
            property real gripY: 0

            Accessible.ignored: true
            anchors.fill: parent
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
