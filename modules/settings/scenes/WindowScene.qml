pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings
import "../../../components/squircle.js" as Squircle
import "window-scenes.js" as Scenes

Item {
    id: root

    property string scene: "layout"
    property string layout: "dwindle"
    property var options: ({})
    property bool seen: true
    property int passes: 2

    property real frame: 0
    property real gap: 4
    property real bend: Appearance.rounding.small
    property real outer: 0
    property real power: Appearance.rounding.power
    property real lineWidth: 1
    property real menuWidth: root.width * 0.25
    property bool ringOver: true
    property bool detailed: false

    property color pane: Appearance.colour.pane
    property color line: Appearance.colour.separator
    property color lineFront: root.line
    property color skin: root.pane
    property color ink: Appearance.colour.text

    readonly property var plan: Scenes.scene(root.scene, Object.assign({
        layout: root.layout
    }, root.options))
    readonly property var now: Scenes.moment(root.plan, clock.value * root.plan.length)
    readonly property rect area: Qt.rect(root.frame, root.frame, Math.max(0, root.width - root.frame * 2), Math.max(0, root.height - root.frame * 2))
    readonly property var room: ({
            x: root.area.x,
            y: root.area.y,
            w: root.area.width,
            h: root.area.height
        })
    readonly property var whole: ({
            w: root.width,
            h: root.height
        })
    property real mark: Math.max(12, Math.min(root.width, root.height) * 0.09)
    readonly property var icons: ({
            a: "public",
            b: "terminal",
            c: "edit_note",
            d: "folder",
            e: "music_note"
        })

    onPlanChanged: clock.replay()

    SceneClock {
        id: clock

        function replay(): void {
            clock.rested = false;
            clock.t = 0;
            if (clock.moving) {
                clock.run.restart();
                clock.rest.restart();
            }
        }

        seen: root.seen
        live: root.visible
        duration: root.plan.length
        passes: root.passes
    }

    Item {
        anchors.fill: parent
        clip: true

        Repeater {
            model: ["a", "b", "c", "d", "e"]

            delegate: SquircleRect {
                id: win

                required property string modelData

                readonly property var tile: root.now.tiles[win.modelData]
                readonly property var spot: Scenes.placed(win.tile, root.now, root.room, root.whole, root.gap)

                x: win.spot.x
                y: win.spot.y
                z: win.tile.full > 0 ? 2 : win.tile.held > 0 ? 3 : 0
                width: win.spot.w
                height: win.spot.h
                scale: win.spot.scale
                visible: win.tile.there && win.tile.seen > 0
                opacity: win.tile.seen * (win.tile.front ? 1 : 1 - root.now.full)
                radius: Math.max(0, root.bend * (1 - win.tile.full))
                cornerPower: root.power
                color: root.pane
                stroke: win.tile.front ? root.lineFront : root.line
                strokeWidth: root.lineWidth * (1 - win.tile.full)

                Icon {
                    x: root.detailed ? root.mark * 0.7 : (win.width - width) / 2
                    y: root.detailed ? root.mark * 0.6 : (win.height - height) / 2
                    visible: win.width > width * 1.4 && win.height > height * 1.2
                    name: root.icons[win.modelData]
                    size: root.mark
                    fill: 1
                    color: win.tile.front ? root.ink : Qt.alpha(root.ink, 0.6)
                }

                Column {
                    visible: root.detailed
                    x: root.mark * 0.75
                    y: root.mark * 2.1
                    spacing: root.mark * 0.45

                    Repeater {
                        model: [0.9, 0.7, 0.82, 0.5, 0.76].slice(0, Math.max(0, Math.floor((win.height - root.mark * 2.6) / (root.mark * 0.7))))

                        delegate: SquircleRect {
                            required property real modelData

                            width: Math.max(0, win.width - root.mark * 1.5) * modelData
                            height: root.mark * 0.25
                            pill: "object"
                            color: Qt.alpha(root.ink, 0.16)
                        }
                    }
                }
            }
        }

        SquircleRect {
            readonly property var tabs: root.now.tabs

            visible: !!tabs && tabs.seen > 0
            opacity: tabs?.seen ?? 0
            x: root.area.x + (tabs?.x ?? 0) * root.area.width + root.gap
            y: root.area.y
            width: (tabs?.w ?? 0) * root.area.width - root.gap
            height: (tabs?.h ?? 0) * root.area.height
            radius: root.bend / 2.2
            color: Qt.alpha(root.pane, 0.6)

            SquircleRect {
                x: (parent.tabs?.on ?? 0) * parent.width / 2
                width: parent.width / 2
                height: parent.height
                radius: root.bend / 2.2
                color: root.pane
                stroke: root.lineFront
                strokeWidth: root.lineWidth
            }

            Repeater {
                model: ["terminal", "edit_note"]

                delegate: Icon {
                    required property string modelData
                    required property int index

                    x: parent.width / 2 * (index + 0.5) - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    visible: parent.height > size
                    name: modelData
                    size: Math.min(root.mark, parent.height * 0.8)
                    fill: 1
                    color: root.ink
                }
            }
        }

        Row {
            x: (root.width - width) / 2
            y: root.area.y + root.gap * 2 - (1 - root.now.shelf) * height
            z: 2
            spacing: root.gap * 2
            visible: root.now.shelf > 0.01
            opacity: root.now.shelf

            Repeater {
                model: 3

                delegate: SquircleRect {
                    id: plate

                    required property int index

                    width: root.width * 0.15
                    height: root.height * 0.15
                    radius: root.bend * 0.6
                    cornerPower: root.power
                    color: root.skin
                    stroke: plate.index === 0 ? root.ink : root.line
                    strokeWidth: Math.max(1, root.lineWidth)

                    StyledText {
                        Accessible.ignored: true
                        anchors.centerIn: parent
                        text: String(plate.index + 1)
                        color: plate.index === 0 ? root.ink : Qt.alpha(root.ink, 0.6)
                    }
                }
            }
        }

        SquircleRect {
            readonly property real reach: root.menuWidth * out.value

            x: root.area.x - 1
            y: root.area.y - 1
            z: 2
            width: reach
            height: root.area.height * 0.72
            visible: out.value > 0.001
            topLeftRadius: root.bend
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: Math.min(root.bend * 1.4, reach)
            cornerPower: root.power
            color: Qt.alpha(root.skin, 1)
            stroke: root.line
            strokeWidth: 1
            clip: true

            Column {
                x: root.mark
                y: root.mark
                spacing: root.mark * 0.8

                Repeater {
                    model: 4

                    delegate: SquircleRect {
                        required property int index

                        width: root.menuWidth - root.mark * 2
                        height: root.mark * (index ? 1.1 : 1.5)
                        radius: root.bend / 2.2
                        color: Qt.alpha(root.ink, index ? 0.1 : 0.2)
                    }
                }
            }
        }

        Shape {
            anchors.fill: parent
            z: root.now.full > 0 && !root.ringOver ? 1 : 4
            visible: root.frame > 0
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                id: ring

                readonly property real inset: root.frame + (Math.min(root.frame, 3) - root.frame) * root.now.full

                fillColor: root.skin
                strokeColor: "transparent"
                fillRule: ShapePath.OddEvenFill

                PathSvg {
                    path: root.width <= 0 || root.height <= 0 ? "" : `${Squircle.path(root.width, root.height, root.outer, root.outer, root.outer, root.outer, root.power)} ${Squircle.path(root.width - ring.inset * 2, root.height - ring.inset * 2, root.bend, root.bend, root.bend, root.bend, root.power, ring.inset, ring.inset)}`
                }
            }
        }

        Icon {
            z: 5
            x: root.area.x + root.now.hand.x * root.area.width
            y: root.area.y + root.now.hand.y * root.area.height
            visible: root.now.hand.seen > 0.01
            opacity: root.now.hand.seen
            name: "arrow_selector_tool"
            size: root.mark * 1.2
            fill: 1
            color: root.ink
        }
    }

    Follow {
        id: out

        target: root.now.menu ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.001
        startsAtTarget: true
    }
}
