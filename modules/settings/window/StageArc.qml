import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings

StagePart {
    id: root

    property bool out: false

    readonly property real radius: 130 * Math.max(1, SettingsState.v("arcSize") ?? 1.5)
    readonly property real band: 34

    part: "arc"
    width: root.radius + root.band
    height: root.radius * 2 + root.band
    y: (root.stage.height - height) / 2
    x: root.stage.width - width + slide.value
    presence: !root.out ? 0 : SettingsState.v("arcEdge") ? 1 : 0.3

    Follow {
        id: slide

        target: root.out ? 0 : root.width * 0.7
        speed: Appearance.animation.revealSpeed
        epsilon: 0.5
        startsAtTarget: true
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Appearance.colour.surfaceSolid
            strokeWidth: root.band
            capStyle: ShapePath.FlatCap

            PathAngleArc {
                centerX: root.width
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 90
                sweepAngle: 180
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: Appearance.colour.fillStronger
            strokeWidth: 8
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 98
                sweepAngle: 164
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: Appearance.colour.chosen
            strokeWidth: 8
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 180
                sweepAngle: 82
            }
        }
    }
}
