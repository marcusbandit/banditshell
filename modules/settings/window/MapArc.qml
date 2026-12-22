pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings

MapBlock {
    id: root

    readonly property real size: SettingsState.v("arcSize")
    readonly property real reach: root.map.unit * (15 + (18 * root.size - 15) * root.focal)
    readonly property real band: Math.max(12, root.map.unit * (6 + (9 * root.size - 6) * root.focal))

    part: "quick"
    plain: true
    present: SettingsState.v("arcEdge")
    leaves: Qt.point(1, 0)
    opened: {
        const reach = root.map.unit * 18 * root.size;
        const band = root.map.unit * 9 * root.size;
        const h = reach * 2 + band;
        const w = reach + band / 2;
        return Qt.rect(root.map.across - w, (root.map.down - h) / 2, w, h);
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: SettingsLook.pane
            strokeWidth: root.band
            capStyle: ShapePath.FlatCap

            PathAngleArc {
                centerX: root.width
                centerY: root.height / 2
                radiusX: root.reach
                radiusY: root.reach
                startAngle: 90
                sweepAngle: 180
            }
        }
    }

    Repeater {
        model: ["wifi", "bluetooth", "volume_up", "do_not_disturb_off", "more_horiz"]

        delegate: Icon {
            required property string modelData
            required property int index

            readonly property real turn: Math.PI * (0.5 + (index + 0.5) / 5)

            x: root.width + Math.cos(turn) * root.reach - width / 2
            y: root.height / 2 - Math.sin(turn) * root.reach - height / 2
            visible: opacity > 0
            opacity: root.focal * 2 - 1
            name: modelData
            fill: 1
            size: root.band * 0.5
            color: root.ink
        }
    }

    SquircleRect {
        id: name

        anchors.verticalCenter: parent.verticalCenter
        width: tag.full + root.map.gap * 2
        height: Math.max(30, root.map.unit * 8)
        visible: root.map.named && opacity > 0
        opacity: 1 - root.focal * 2
        radius: height * 0.3
        color: root.skin
        stroke: root.outline
        strokeWidth: root.outlineWidth

        MapLabel {
            id: tag

            anchors.centerIn: parent
            part: "quick"
            named: root.map.named
            ink: root.ink
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        x: root.width - width - 2
        visible: !root.map.named || root.focal > 0.5
        name: root.focal < 0.5 ? root.place.icon : SettingsState.v("arcSounds") ? "music_note" : "music_off"
        fill: 1
        size: Math.min(root.focal > 0.5 ? 40 : 22, root.reach - root.band / 2 - 2)
        color: root.ink
    }
}
