pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "samples.js" as Samples

SquircleRect {
    id: root

    property real unit: 4

    readonly property bool list: SettingsState.v("filesView") === "list"
    readonly property bool raw: SettingsState.v("filesMarkdown") === "raw"
    readonly property var items: Samples.ordered(String(SettingsState.v("filesSort")), !!SettingsState.v("filesReversed"), !!SettingsState.v("filesHidden"))
    readonly property var palette: Appearance.colour.terminalPalette
    readonly property real step: zoomed.value

    radius: Math.max(8, root.unit * 3)
    color: SettingsLook.pane
    stroke: SettingsLook.line
    strokeWidth: 1

    component Even: Follow {
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    component Bar: SquircleRect {
        height: Math.max(2, root.unit * 1.6)
        pill: "object"
        color: Appearance.colour.fillStronger
    }

    Even {
        id: zoomed

        target: Number(SettingsState.v("filesZoom")) || 1
    }

    Column {
        id: places

        x: root.unit * 4
        y: root.unit * 6
        width: root.width * 0.13
        spacing: root.unit * 4

        Repeater {
            model: [0.8, 0.6, 0.9, 0.5]

            delegate: Bar {
                required property real modelData
                required property int index

                width: places.width * modelData
                color: index === 0 ? Appearance.colour.text : Appearance.colour.fillStronger
            }
        }
    }

    Item {
        id: view

        x: places.x + places.width + root.unit * 4
        y: root.unit * 5
        width: paper.x - x - root.unit * 4
        height: shell.y - y - root.unit * 2
        clip: true

        readonly property real cell: root.unit * 17 * root.step
        readonly property int across: root.list ? 1 : Math.max(1, Math.floor(width / view.cell))
        readonly property real line: root.list ? root.unit * 8 * root.step : view.cell * 0.92

        Repeater {
            model: Samples.ITEMS

            delegate: Item {
                id: file

                required property var modelData

                readonly property int place: root.items.findIndex(i => i.name === file.modelData.name)
                readonly property real mark: root.list ? view.line * 0.72 : view.cell * 0.5

                visible: file.place >= 0
                x: file.place % view.across * (root.list ? view.width : view.width / view.across)
                y: Math.floor(file.place / view.across) * view.line
                width: root.list ? view.width : view.width / view.across
                height: view.line
                opacity: file.modelData.name[0] === "." ? 0.5 : 1

                Icon {
                    x: root.list ? 0 : (parent.width - width) / 2
                    y: root.list ? (parent.height - height) / 2 : 0
                    name: file.modelData.icon
                    fill: 1
                    size: file.mark
                    color: Appearance.colour.text
                }

                MapText {
                    x: root.list ? file.mark + root.unit * 2 : (parent.width - implicitWidth) / 2
                    y: root.list ? (parent.height - implicitHeight) / 2 : file.mark + root.unit
                    room: root.list ? parent.width * 0.55 : parent.width * 0.94
                    tall: root.list ? view.line * 0.8 : view.cell * 0.26
                    text: file.modelData.name
                    ink: Appearance.colour.text
                }

                MapText {
                    visible: root.list
                    x: parent.width - implicitWidth
                    y: (parent.height - implicitHeight) / 2
                    room: parent.width * 0.3
                    tall: view.line * 0.7
                    text: String(SettingsState.v("filesSort")) === "size" ? file.modelData.weight : file.modelData.day
                    ink: Appearance.colour.textDim
                }
            }
        }
    }

    Item {
        id: paper

        x: root.width - width - root.unit * 4
        y: root.unit * 5
        width: root.width * 0.24
        height: view.height
        clip: true

        SquircleRect {
            anchors.fill: parent
            radius: root.unit * 2
            color: Appearance.colour.fill
        }

        Column {
            x: root.unit * 3
            y: root.unit * 3
            width: parent.width - x * 2
            spacing: root.unit * 2.4

            MapText {
                room: parent.width
                tall: root.unit * (root.raw ? 6 : 9)
                big: !root.raw
                text: root.raw ? "# Trip" : "Trip"
                ink: Appearance.colour.text
            }

            Repeater {
                model: ["Pack the tent", "Buy bread"]

                delegate: Row {
                    id: item

                    required property string modelData

                    spacing: root.unit * 1.5

                    SquircleRect {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root.raw
                        width: Math.max(3, root.unit * 1.6)
                        height: width
                        pill: "object"
                        color: Appearance.colour.text
                    }

                    MapText {
                        room: paper.width - root.unit * 10
                        tall: root.unit * 6
                        text: root.raw ? `- ${item.modelData}` : item.modelData
                        ink: Appearance.colour.textDim
                    }
                }
            }
        }
    }

    SquircleRect {
        id: shell

        readonly property real line: root.unit * 1.75
        readonly property int rows: Math.round(tall.value)

        x: root.unit * 4
        y: root.height - height - root.unit * 4
        width: root.width - x * 2
        height: shell.line * tall.value + root.unit * 2
        radius: root.unit * 2
        color: root.palette[0]
        clip: true

        Even {
            id: tall

            target: Number(SettingsState.v("termRows"))
        }

        Repeater {
            model: Math.min(40, shell.rows)

            delegate: Row {
                id: said

                required property int index

                x: root.unit * 2
                y: root.unit + said.index * shell.line
                spacing: root.unit

                Repeater {
                    model: Samples.lineAt(said.index)

                    delegate: SquircleRect {
                        required property var modelData

                        width: root.unit * modelData[1]
                        height: Math.max(1, shell.line * 0.5)
                        pill: "object"
                        color: root.palette[modelData[0]]
                    }
                }
            }
        }

        StyledText {
            Accessible.ignored: true
            anchors.right: parent.right
            anchors.rightMargin: root.unit * 5
            anchors.verticalCenter: parent.verticalCenter
            text: "Ag 01"
            font.family: SettingsState.v("termFont") || Appearance.font.family
            font.pixelSize: Appearance.font.size.large
            color: root.palette[7]
        }

        SquircleRect {
            readonly property real share: Math.max(0.12, Math.min(1, 1 - Math.log(Number(SettingsState.v("termScroll")) / 1000) / Math.log(50) * 0.88))

            anchors.right: parent.right
            anchors.rightMargin: root.unit
            y: parent.height - height - root.unit
            width: Math.max(2, root.unit)
            height: (parent.height - root.unit * 2) * share
            pill: "object"
            color: root.palette[8]
        }
    }
}
