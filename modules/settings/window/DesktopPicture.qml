import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings
import "../../../components/squircle.js" as Squircle
import "../places.js" as Places

Item {
    id: root

    property string screen: ""
    property real aspect: 16 / 9
    property string subject: ""
    property string pointed: ""
    property real near: 0

    readonly property real stageHeight: 780
    readonly property real stageWidth: Math.round(root.stageHeight * root.aspect)

    readonly property string eye: root.subject && SettingsView.hovered ? Places.eyeOf(SettingsView.place, SettingsView.hovered) : ""
    property string held: ""

    readonly property rect sight: stage.sight(root.subject || root.held, root.eye)

    signal picked(string part)

    onSubjectChanged: if (root.subject) {
        root.held = root.subject;
        if (root.near < 0.01) {
            for (const f of [sightX, sightY, sightW, sightH])
                f.snap();
        }
    }

    readonly property real farScale: Math.min(root.width / root.stageWidth, root.height / root.stageHeight)
    readonly property real nearScale: Math.max(root.width / root.stageWidth, root.height / root.stageHeight, Math.min(root.width / Math.max(1, sightW.value), root.height / Math.max(1, sightH.value)))
    readonly property real zoom: Math.exp(Math.log(Math.max(0.01, root.farScale)) * (1 - root.near) + Math.log(Math.max(0.01, root.nearScale)) * root.near)

    function clamped(centre: real, room: real, whole: real): real {
        const span = room / root.zoom;
        return span >= whole ? (whole - span) / 2 : Math.max(0, Math.min(whole - span, centre - span / 2));
    }

    readonly property real viewX: root.clamped(root.stageWidth / 2 * (1 - root.near) + (sightX.value + sightW.value / 2) * root.near, root.width, root.stageWidth)
    readonly property real viewY: root.clamped(root.stageHeight / 2 * (1 - root.near) + (sightY.value + sightH.value / 2) * root.near, root.height, root.stageHeight)

    clip: true

    component Pan: Follow {
        speed: Appearance.animation.railSpeed
        epsilon: 0.5
        startsAtTarget: true
    }

    Pan {
        id: sightX

        target: root.sight.x
    }

    Pan {
        id: sightY

        target: root.sight.y
    }

    Pan {
        id: sightW

        target: root.sight.width
    }

    Pan {
        id: sightH

        target: root.sight.height
    }

    DesktopStage {
        id: stage

        width: root.stageWidth
        height: root.stageHeight
        transformOrigin: Item.TopLeft
        scale: root.zoom
        x: -root.viewX * root.zoom
        y: -root.viewY * root.zoom
        screen: root.screen
        subject: root.subject
        pickable: root.subject === ""
        unfolded: root.subject === "sidebar" && root.eye === "rail middle"
        lit: root.subject ? "" : root.pointed
        onPointed: part => root.pointed = part
        onUnpointed: part => {
            if (root.pointed === part)
                root.pointed = "";
        }
        onPicked: part => root.picked(part)
    }

    Item {
        id: mark

        readonly property bool shown: root.pointed !== "" && root.subject === "" && root.near < 0.01
        readonly property rect box: root.pointed ? stage.boxOf(root.pointed) : Qt.rect(0, 0, 0, 0)
        readonly property real l: Math.max(2, stage.x + mark.box.x * root.zoom - 6)
        readonly property real t: Math.max(2, stage.y + mark.box.y * root.zoom - 6)
        readonly property real r: Math.min(root.width - 2, stage.x + (mark.box.x + mark.box.width) * root.zoom + 6)
        readonly property real b: Math.min(root.height - 2, stage.y + (mark.box.y + mark.box.height) * root.zoom + 6)

        x: mark.l
        y: mark.t
        width: mark.r - mark.l
        height: mark.b - mark.t
        opacity: shine.value
        visible: opacity > 0

        Follow {
            id: shine

            target: mark.shown ? 1 : 0
            speed: Appearance.animation.snapSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }

        SquircleRect {
            anchors.fill: parent
            radius: Math.min(Appearance.rounding.normal, width / 2)
            stroke: "white"
            strokeWidth: 2
        }

        SquircleRect {
            readonly property bool beside: mark.width < width + 20

            width: name.implicitWidth + 28
            height: name.implicitHeight + 14
            x: beside ? (mark.x + mark.width / 2 < root.width / 2 ? mark.width + 8 : -width - 8) : (mark.width - width) / 2
            y: beside || mark.height > root.height - 100 ? (mark.height - height) / 2 : mark.y > height + 10 ? -height - 8 : mark.height + 8
            radius: Appearance.rounding.normal * 0.8
            color: Appearance.colour.chosen

            StyledText {
                id: name

                anchors.centerIn: parent
                text: Places.PLACE_BY_ID[root.pointed]?.name ?? ""
                font.weight: Font.DemiBold
                color: Appearance.colour.onChosen
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Appearance.colour.surfaceSolid
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                readonly property real r: Appearance.rounding.large

                path: `M -1 -1 H ${root.width + 1} V ${root.height + 1} H -1 Z ${Squircle.outline(root.width, root.height, r, r, r, r, Appearance.rounding.power)}`
            }
        }
    }
}
