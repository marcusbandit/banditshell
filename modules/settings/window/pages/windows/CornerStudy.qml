import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import qs.services
import "../../../../../components/squircle.js" as Squircle

Item {
    id: root

    property real corner: Appearance.rounding.normal - 4
    readonly property real zoom: 3
    readonly property bool bare: SettingsState.v("bare")
    readonly property real frame: (root.bare ? 0 : SettingsState.v("border")) * root.zoom
    readonly property real bend: SettingsState.v("rounding") * root.zoom
    readonly property real power: SettingsState.v("power")
    readonly property real thick: Math.max(1, SettingsState.v("borderSize") * root.zoom)
    readonly property real gap: SettingsState.v("gapsIn") * root.zoom
    readonly property real outer: SettingsState.v("roundOuter") ? (SettingsState.v("rounding") + SettingsState.v("borderSize")) * root.zoom : 0
    readonly property color edge: SettingsState.v("pushBorders") ? Appearance.colour.accent : SettingsLook.line
    readonly property rect window: Qt.rect(root.frame, root.frame, root.width * 0.72 - root.frame - root.gap, root.height)

    clip: true

    SquircleRect {
        width: sheet.width
        height: sheet.height
        radius: 0
        color: Appearance.colour.frame
    }

    SquircleRect {
        id: sheet

        width: root.width * 1.5
        height: root.height * 1.5
        radius: root.outer
        topRightRadius: 0
        bottomLeftRadius: 0
        cornerPower: root.power
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.16)
    }

    SquircleImage {
        width: sheet.width
        height: sheet.height
        radius: root.outer
        power: root.power
        source: SettingsState.v("wallOn") ? Wallpaper.faceOf(Wallpaper.shownOn(Settings.screenName)) : ""
        decodeWidth: 800
        decodeHeight: 600
    }

    Shape {
        width: sheet.width
        height: sheet.height
        visible: root.frame > 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: SettingsLook.pane
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: `${Squircle.path(sheet.width, sheet.height, root.outer, 0, 0, 0, root.power)} ${Squircle.path(sheet.width, sheet.height, root.bend, 0, 0, 0, root.power, root.frame, root.frame)}`
            }
        }
    }

    layer.enabled: true
    layer.effect: ShaderEffect {
        property real corner: root.corner
        property real power: Appearance.rounding.power
        property vector2d extent: Qt.vector2d(root.width, root.height)
        property vector4d crop: Qt.vector4d(0, 0, 1, 1)
        property vector4d notch: Qt.vector4d(0, 0, 0, 0)

        fragmentShader: Qt.resolvedUrl("../../../../../components/cutoutsquircle.frag.qsb")
    }

    component Pane: SquircleRect {
        radius: root.bend
        cornerPower: root.power
        color: SettingsLook.pane
        stroke: root.edge
        strokeWidth: root.thick
    }

    Pane {
        x: root.window.x
        y: root.window.y
        width: root.window.width
        height: root.height * 1.4

        SquircleRect {
            width: root.bend * 2
            height: width
            visible: root.bend > 0 && root.power > 2 && SettingsState.changes[0]?.k === "power"
            pill: "object"
            color: "transparent"
            stroke: Qt.alpha(Appearance.colour.text, 0.4)
            strokeWidth: 1
        }

        Column {
            x: Math.max(24, root.bend * 0.6) + root.thick
            y: x
            spacing: 12

            Repeater {
                model: [0.6, 0.85, 0.7, 0.8, 0.45, 0.75]

                delegate: SquircleRect {
                    required property real modelData

                    width: (root.window.width - parent.x * 2) * modelData
                    height: 8
                    pill: "object"
                    color: Qt.alpha(Appearance.colour.text, 0.16)
                }
            }
        }
    }

    Pane {
        x: root.width * 0.72 + root.gap
        y: root.frame
        width: root.width
        height: root.height * 1.4
        stroke: SettingsLook.line
    }
}
