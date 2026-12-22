pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.scenes

MapBlock {
    id: root

    readonly property bool bare: SettingsState.v("bare")
    readonly property real frame: root.bare ? 0 : SettingsState.v("border") * root.map.zoom
    readonly property real bend: root.bare ? 0 : SettingsState.v("rounding") * root.map.zoom * 1.4
    readonly property real power: SettingsState.v("power")
    readonly property string layout: SettingsView.layoutHover || SettingsState.v("layout")
    readonly property string scene: !root.focused ? "layout" : ({
            anim: "pace",
            edgeLift: "lift",
            dropMode: "drop",
            followSent: "send",
            workspaceSlide: "slide",
            fullscreenEdge: "full",
            menuW: "menu"
        })[root.map.recent] ?? "layout"

    part: "windows"
    plain: true
    leaves: Qt.point(-1, 0)
    radius: Math.max(root.map.unit * 2 * (1 - root.focal), root.bend)
    opened: Qt.rect(0, 0, root.map.across, root.map.down)

    Loader {
        anchors.fill: parent
        active: root.focal > 0
        opacity: root.focal

        sourceComponent: WindowScene {
            scene: root.scene
            layout: root.layout
            options: ({
                    on: SettingsState.v("edgeLift"),
                    mode: SettingsState.v("dropMode"),
                    follow: SettingsState.v("followSent"),
                    slide: SettingsState.v("reduceMotion") ? 0 : SettingsState.v("workspaceSlide"),
                    tried: SettingsState.changes[0]?.t ?? 0
                })
            passes: root.scene === "layout" ? 1 : 3
            detailed: true
            frame: root.frame
            gap: SettingsState.v("gapsIn") * root.map.zoom
            bend: root.bend
            outer: SettingsState.v("roundOuter") ? root.map.corner : 0
            power: root.power
            lineWidth: Math.max(1, SettingsState.v("borderSize") * root.map.zoom * 1.4)
            line: SettingsLook.line
            lineFront: SettingsState.v("pushBorders") ? Appearance.colour.accent : SettingsLook.line
            menuWidth: SettingsState.v("menuW") * root.map.zoom
            ringOver: SettingsState.v("fullscreenEdge")
            pane: SettingsLook.pane
            skin: root.skin
            ink: root.ink
        }
    }

    Repeater {
        model: 2

        delegate: SquircleRect {
            id: pane

            required property int index

            readonly property bool front: pane.index === 0 && root.map.subject === "colours" && SettingsState.v("pushBorders")
            readonly property real split: Math.round(root.height * 0.62)

            y: pane.index ? pane.split + root.map.gap / 2 : 0
            width: root.width
            height: pane.index ? root.height - y : pane.split - root.map.gap / 2
            visible: opacity > 0
            opacity: 1 - root.focal
            radius: root.radius
            color: root.skin
            stroke: pane.front && !root.hot ? Appearance.colour.accent : root.outline
            strokeWidth: pane.front ? 2 : root.outlineWidth

            SquircleRect {
                id: strip

                x: root.map.gap
                y: root.map.gap
                width: parent.width - root.map.gap * 2
                height: pane.index ? root.map.titled * 0.6 : root.map.titled
                radius: root.radius * 0.7
                color: root.faint

                MapLabel {
                    x: Math.max(6, root.map.gap * 0.7)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pane.index === 0
                    part: "windows"
                    named: root.map.named
                    ink: root.ink
                }
            }

            Column {
                x: root.map.gap * 1.5
                y: strip.y + strip.height + root.map.gap
                spacing: Math.max(6, root.map.unit * 3)

                Repeater {
                    model: [0.9, 0.7, 0.8, 0.5].slice(0, Math.max(0, Math.floor((pane.height - strip.y - strip.height - root.map.gap * 1.5) / (Math.max(4, root.map.unit * 1.7) + Math.max(6, root.map.unit * 3)))))

                    delegate: MapBar {
                        required property real modelData

                        map: root.map
                        width: (pane.width - root.map.gap * 3) * modelData
                        color: root.faint
                    }
                }
            }
        }
    }
}
