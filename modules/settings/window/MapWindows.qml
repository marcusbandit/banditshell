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
    readonly property bool menu: SettingsState.changes[0]?.k === "menuW" && root.focused
    readonly property string layout: SettingsState.v("layout")

    part: "windows"
    plain: true
    leaves: Qt.point(-1, 0)
    radius: Math.max(root.map.unit * 2 * (1 - root.focal), root.bend)
    opened: Qt.rect(0, 0, root.map.across, root.map.down)

    SquircleRect {
        anchors.fill: parent
        visible: root.focal > 0
        opacity: root.focal
        radius: SettingsState.v("roundOuter") ? root.map.corner : 0
        color: root.bare ? "transparent" : root.skin

        SquircleRect {
            anchors.fill: parent
            anchors.margins: root.frame
            radius: root.bend
            cornerPower: root.power
            color: root.map.empty
        }
    }

    Loader {
        readonly property string key: `${root.layout} ${SettingsState.v("anim")} ${SettingsState.v("reduceMotion")}`

        anchors.fill: parent
        anchors.margins: root.frame
        active: root.focal > 0
        opacity: root.focal
        onKeyChanged: {
            active = false;
            active = Qt.binding(() => root.focal > 0);
        }

        sourceComponent: LayoutMini {
            layout: root.layout
            backed: false
            pane: root.hue
            edge: SettingsState.v("pushBorders") && SettingsState.v("sourceEdits") ? Appearance.colour.text : "transparent"
            edgeWidth: 3
            winRadius: root.bend
            winPower: root.power
            pace: SettingsState.v("anim") / 220
        }
    }

    SquircleRect {
        x: root.frame
        y: root.frame
        width: SettingsState.v("menuW") * root.map.zoom
        height: root.map.down * 0.7
        visible: opacity > 0
        opacity: root.menu ? 1 : 0
        topLeftRadius: root.bend
        topRightRadius: 0
        bottomLeftRadius: 0
        bottomRightRadius: root.bend
        color: Appearance.blend(root.hue, root.ink, 0.25)

        Icon {
            x: root.map.gap
            y: root.map.gap
            name: "menu"
            size: 24
            color: root.ink
        }
    }

    Repeater {
        model: 2

        delegate: SquircleRect {
            id: pane

            required property int index

            readonly property real split: Math.round(root.height * 0.62)

            y: pane.index ? pane.split + root.map.gap / 2 : 0
            width: root.width
            height: pane.index ? root.height - y : pane.split - root.map.gap / 2
            visible: opacity > 0
            opacity: 1 - root.focal
            radius: root.radius
            color: root.skin
            stroke: root.outline
            strokeWidth: root.outlineWidth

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

    MapLabel {
        x: root.width * 0.04 + root.frame + root.map.gap
        y: root.height * 0.06 + root.frame + root.map.gap
        visible: opacity > 0
        opacity: root.focal
        part: "windows"
        named: root.map.named
        ink: root.ink
        glyph: 26
    }
}
