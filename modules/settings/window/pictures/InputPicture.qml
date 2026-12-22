pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../boards.js" as Boards

Item {
    id: root

    required property ScreenMap map
    required property string shown

    readonly property real unit: root.map.unit
    readonly property real side: root.map.across * 0.07
    readonly property real gap: root.unit * 4
    readonly property color ink: Appearance.colour.text
    readonly property color faint: Appearance.colour.fillStronger
    readonly property bool pads: SettingsState.touchpads.length > 0
    readonly property real wide: root.width - root.side * 2
    readonly property var codes: SettingsState.kbLayouts.map(l => l.code.replace(/\(.*\)$/, "").toUpperCase())

    component Even: Follow {
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    component Panel: SquircleRect {
        radius: Math.max(8, root.unit * 3)
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 1
    }

    Panel {
        id: page

        x: root.side
        y: root.unit * 9
        width: root.wide
        height: root.unit * 39

        SquircleRect {
            id: cap

            x: root.unit * 4
            y: root.unit * 4
            width: root.unit * 11
            height: width
            radius: root.unit * 2
            color: Appearance.colour.chosen

            MapText {
                anchors.centerIn: parent
                room: parent.width * 0.7
                tall: parent.height * 0.7
                text: "A"
                ink: SettingsLook.inkOn(Appearance.colour.chosen)
            }
        }

        Item {
            id: ruler

            readonly property real wait: delayed.value
            readonly property real beat: 1 / Math.max(1, rated.value)
            readonly property int strikes: Math.max(0, Math.min(60, Math.floor((1 - ruler.wait) / ruler.beat) + 1))

            x: cap.x + cap.width + root.unit * 3
            y: cap.y
            width: page.width - x - root.unit * 5
            height: cap.height

            Even {
                id: delayed

                target: SettingsState.v("kbDelay") / 1000
            }

            Even {
                id: rated

                target: SettingsState.v("kbRate")
            }

            Repeater {
                model: 61

                delegate: SquircleRect {
                    required property int index

                    visible: index <= ruler.strikes
                    x: (index === 0 ? 0 : ruler.wait + (index - 1) * ruler.beat) * (ruler.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(2, root.unit * 0.9)
                    height: parent.height * (index === 0 ? 0.8 : 0.5)
                    pill: "object"
                    color: index === 0 ? root.ink : Appearance.colour.textDim
                }
            }
        }

        Item {
            id: lines

            readonly property bool natural: !!SettingsState.v(root.pads ? "naturalScroll" : "mouseNatural")

            x: root.unit * 5
            y: root.unit * 20
            width: page.width - root.unit * 10
            height: page.height - y - root.unit * 3
            clip: true

            Even {
                id: slid

                target: lines.natural ? 1 : 0
                speed: Appearance.animation.settleSpeed
            }

            Repeater {
                model: 7

                delegate: SquircleRect {
                    required property int index

                    y: root.unit * 5 * (index - 2 + slid.value * 2)
                    width: lines.width * [0.5, 0.62, 0.44, 0.7, 0.56, 0.66, 0.4][index]
                    height: Math.max(2, root.unit * 1.6)
                    pill: "object"
                    color: root.faint
                }
            }

            SquircleRect {
                x: parent.width - width
                width: Math.max(3, root.unit * 1.2)
                height: parent.height * 0.45
                y: (parent.height - height) * (1 - slid.value)
                pill: "object"
                color: root.ink
            }
        }
    }

    Item {
        id: glide

        readonly property real length: page.width * 0.3 * Math.max(0.06, 1 + quick.value)

        x: page.x + page.width * 0.3
        y: page.y + page.height * 0.72
        width: glide.length
        height: 1

        Even {
            id: quick

            target: Number(SettingsState.v("mouseSpeed")) || 0
        }

        Repeater {
            model: Math.ceil(glide.length / Math.max(4, root.unit * 3))

            delegate: SquircleRect {
                required property int index

                x: index * Math.max(4, root.unit * 3)
                width: Math.max(2, root.unit * 1)
                height: width
                pill: "object"
                color: Appearance.colour.textDim
            }
        }

        Icon {
            x: glide.length
            y: -height * 0.3
            name: "arrow_selector_tool"
            fill: 1
            size: Math.max(16, root.unit * 9)
            color: root.ink
        }
    }

    Panel {
        id: board

        readonly property var cells: Boards.rects(Boards.board("ansi"))
        readonly property real pitch: (width - root.unit * 5) / 15

        x: root.side
        y: page.y + page.height + root.gap
        width: Math.min(root.wide * (root.pads ? 0.5 : 0.66), root.height * 1.5)
        height: root.height - y - root.unit * 7

        Item {
            x: root.unit * 2.5
            y: root.unit * 2.5
            width: parent.width - x * 2
            height: parent.height - y * 2

            readonly property real tall: height / 5

            Repeater {
                model: board.cells

                delegate: SquircleRect {
                    id: key

                    required property var modelData

                    readonly property bool space: key.modelData.label === "Space"
                    readonly property bool lit: key.modelData.label === "A"

                    x: key.modelData.x * board.pitch
                    y: key.modelData.y * parent.tall
                    width: key.modelData.w * board.pitch - Math.max(1, root.unit * 0.6)
                    height: parent.tall - Math.max(1, root.unit * 0.6)
                    radius: root.unit
                    color: key.lit ? Appearance.colour.chosen : root.faint

                    Row {
                        anchors.centerIn: parent
                        visible: key.space
                        spacing: root.unit * 2

                        Repeater {
                            model: key.space ? root.codes.slice(0, 3) : []

                            delegate: MapText {
                                required property string modelData
                                required property int index

                                room: key.width / 3
                                tall: key.height * 0.92
                                text: modelData
                                ink: index === 0 ? root.ink : Appearance.colour.textFaint
                            }
                        }
                    }
                }
            }
        }
    }

    Panel {
        id: pad

        visible: root.pads
        x: board.x + board.width + root.gap
        y: board.y
        width: mouse.x - root.gap - x
        height: board.height

        SquircleRect {
            readonly property real spot: Math.max(8, root.unit * 6)

            visible: !!SettingsState.v("tapClick")
            x: finger.x + finger.width / 2 - width / 2
            y: finger.y + finger.height / 2 - height / 2
            width: spot * 2
            height: width
            pill: "object"
            stroke: root.ink
            strokeWidth: 2
        }

        SquircleRect {
            x: pad.width * 0.18
            anchors.verticalCenter: finger.verticalCenter
            width: finger.x + finger.width / 2 - x
            height: Math.max(2, root.unit * 1.2)
            pill: "object"
            color: root.faint
        }

        SquircleRect {
            id: finger

            x: pad.width * (0.28 + 0.24 * (1 + padded.value)) - width / 2
            y: (pad.height - height) / 2
            width: Math.max(8, root.unit * 6)
            height: width
            pill: "object"
            color: root.ink

            Even {
                id: padded

                target: Number(SettingsState.v("padSpeed")) || 0
            }
        }
    }

    Panel {
        id: mouse

        x: root.width - root.side - width - (root.pads ? 0 : root.wide * 0.06)
        y: board.y
        width: height * 0.62
        height: board.height
        radius: width / 2

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.14
            width: Math.max(3, root.unit * 1.8)
            height: parent.height * 0.26
            pill: "object"
            color: root.ink
        }

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.5
            size: Math.max(14, root.unit * 9)
            name: SettingsState.v("mouseNatural") ? "arrow_downward" : "arrow_upward"
            color: root.ink
        }
    }

    RecentFact {
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.y + page.height - height / 2
        map: root.map
        drawn: ["kbDelay", "kbRate", "mouseSpeed", "mouseNatural", "naturalScroll", "tapClick", "padSpeed"]
    }
}
