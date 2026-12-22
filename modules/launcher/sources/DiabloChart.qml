pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    property var chart: ({
            points: [],
            ticks: [],
            lines: [],
            peak: 0,
            least: 0
        })
    property string metric: "cost"
    property string title: ""
    property string note: ""
    property int pointed: -1

    readonly property int dot: 10
    readonly property var points: root.chart.points
    readonly property var point: root.points[root.pointed] ?? null
    readonly property var scale: Logic.logScale(root.chart, root.metric)
    readonly property var marks: root.scale.marks
    readonly property var lines: Logic.plotLines(root.chart, root.scale)
    readonly property bool dotted: root.points.length <= 31
    readonly property real gutter: Math.ceil(widest.advanceWidth) + Appearance.padding.normal
    readonly property int every: Math.max(1, Math.ceil(widest.height * (root.scale.high - root.scale.low + 1) / Math.max(1, plot.height)))
    readonly property var ticks: Logic.ticksThatFit(root.chart.ticks, Math.floor(plot.width / (Diablo.readSize * 4)))

    implicitHeight: plot.y + Math.round(Diablo.totalSize * 5) + Diablo.readSize * 1.5

    TextMetrics {
        id: widest

        font.family: Diablo.family
        font.pixelSize: Appearance.font.size.small
        text: root.marks.reduce((most, mark) => mark.text.length > most.length ? mark.text : most, "$0.00")
    }

    StyledText {
        id: heading

        text: root.title
        font.family: Diablo.family
        font.weight: Font.DemiBold
    }

    StyledText {
        anchors.right: parent.right
        anchors.baseline: heading.baseline
        width: Math.min(implicitWidth, root.width - heading.width - Appearance.padding.card)
        elide: Text.ElideRight
        text: root.note
        font.family: Diablo.family
        font.pixelSize: Appearance.font.size.small
        color: Appearance.colour.textDim
    }

    StyledText {
        visible: root.chart.peak <= 0 && !root.note
        anchors.centerIn: plot
        text: "Nothing yet"
        font.family: Diablo.family
        color: Appearance.colour.textDim
    }

    Item {
        id: plot

        x: root.gutter
        y: heading.height + Appearance.padding.card
        width: root.width - x - root.dot / 2
        height: root.height - y - Diablo.readSize * 1.5
        visible: root.chart.peak > 0

        Repeater {
            model: root.marks

            delegate: Rectangle {
                id: mark

                required property var modelData
                required property int index
                readonly property bool labelled: mark.index === 0 || (root.marks.length - 1 - mark.index) % root.every === 0 && mark.modelData.at * plot.height >= widest.height

                y: Math.round(plot.height * (1 - mark.modelData.at))
                width: plot.width
                height: Appearance.stroke.line
                color: Appearance.colour.separator

                StyledText {
                    anchors.right: parent.left
                    anchors.rightMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    visible: mark.labelled
                    text: mark.modelData.text
                    font.family: Diablo.family
                    font.pixelSize: Appearance.font.size.small
                    color: Appearance.colour.textFaint
                }
            }
        }

        Repeater {
            model: root.ticks

            delegate: StyledText {
                required property var modelData

                x: Math.max(0, Math.min(plot.width - width, plot.width * modelData.x - width / 2))
                y: plot.height + Appearance.padding.small
                text: modelData.text
                font.family: Diablo.family
                font.pixelSize: Appearance.font.size.small
                color: Appearance.colour.textFaint
            }
        }

        Rectangle {
            visible: !!root.point
            x: Math.round(plot.width * (root.point?.x ?? 0))
            width: Appearance.stroke.line
            height: parent.height
            color: Appearance.colour.textFaint
        }

        Rectangle {
            x: plot.width * (root.points[0]?.x ?? 0)
            y: plot.height - height / 2
            width: plot.width * (root.points[root.points.length - 1]?.x ?? 0) - x
            height: 2
            color: Appearance.colour.textFaint
        }

        Repeater {
            model: root.lines

            delegate: Shape {
                id: line

                required property var modelData
                readonly property var spots: root.along(line.modelData.heights)

                width: plot.width
                height: plot.height
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 2
                    strokeColor: Diablo.tintOf(line.modelData.id)
                    fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin
                    capStyle: ShapePath.RoundCap

                    PathMultiline {
                        paths: line.modelData.runs.map(run => run.map(i => line.spots[i]))
                    }
                }
            }
        }

        Repeater {
            model: root.dotted ? root.spent() : []

            delegate: SquircleRect {
                required property var modelData

                x: plot.width * modelData.x - width / 2
                y: plot.height * (1 - modelData.height) - height / 2
                width: 6
                height: 6
                pill: "object"
                color: Diablo.tintOf(modelData.id)
            }
        }

        Repeater {
            model: root.point ? root.lines.filter(line => line.values[root.pointed] > 0) : []

            delegate: SquircleRect {
                required property var modelData

                x: plot.width * (root.point?.x ?? 0) - width / 2
                y: plot.height * (1 - (modelData.heights[root.pointed] ?? 0)) - height / 2
                width: root.dot
                height: root.dot
                pill: "object"
                color: Diablo.tintOf(modelData.id)
                stroke: Appearance.colour.surfaceSolid
                strokeWidth: 2
            }
        }

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: mouse => root.pointed = root.nearest(mouse.x / plot.width)
            onExited: root.pointed = -1
        }
    }

    SquircleRect {
        id: card

        readonly property real at: plot.x + plot.width * (root.point?.x ?? 0)
        readonly property real gap: Appearance.padding.card

        visible: !!root.point
        x: card.at - card.gap - width >= plot.x ? card.at - card.gap - width : Math.min(root.width - width, card.at + card.gap)
        y: plot.y
        width: tip.width + Appearance.padding.normal * 2
        height: tip.height + Appearance.padding.normal * 2
        radius: Appearance.rounding.normal
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.text, 0.1)

        Column {
            id: tip

            x: Appearance.padding.normal
            y: Appearance.padding.normal
            width: Math.round(Appearance.sizes.launcherWidth * 0.28)

            Cells {
                width: parent.width
                label: root.point?.name ?? ""
                value: Logic.exact(root.point?.total ?? 0, root.metric)
                strong: true
            }

            Repeater {
                model: root.point ? root.lines.map(line => ({
                            id: line.id,
                            name: line.name,
                            value: line.values[root.pointed] ?? 0
                        })).sort((a, b) => b.value - a.value) : []

                delegate: Cells {
                    required property var modelData

                    width: tip.width
                    label: modelData.name
                    value: Logic.exact(modelData.value, root.metric)
                    tint: Diablo.tintOf(modelData.id)
                }
            }
        }
    }

    function along(heights: var): var {
        return root.points.map((p, i) => Qt.point(plot.width * p.x, plot.height * (1 - (heights[i] ?? 0))));
    }

    function spent(): var {
        const spots = [];
        for (const line of root.lines)
            line.values.forEach((value, i) => {
                if (value > 0)
                    spots.push({
                        id: line.id,
                        x: root.points[i]?.x ?? 0,
                        height: line.heights[i]
                    });
            });
        return spots;
    }

    function nearest(x: real): int {
        let best = 0;
        for (let i = 1; i < root.points.length; i++)
            if (Math.abs(root.points[i].x - x) < Math.abs(root.points[best].x - x))
                best = i;
        return best;
    }

    component Cells: Item {
        id: cells

        property string label: ""
        property string value: ""
        property bool strong: false
        property color tint: "transparent"

        height: amount.implicitHeight

        SquircleRect {
            id: swatch

            visible: cells.tint.a > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            pill: "object"
            color: cells.tint
        }

        StyledText {
            x: swatch.visible ? swatch.width + Appearance.padding.small : 0
            width: amount.x - x - Appearance.padding.small
            elide: Text.ElideRight
            text: cells.label
            font.family: Diablo.family
            font.weight: cells.strong ? Font.DemiBold : Font.Normal
            color: cells.strong ? Appearance.colour.text : Appearance.colour.textDim
        }

        StyledText {
            id: amount

            anchors.right: parent.right
            text: cells.value
            font.family: Diablo.family
            font.weight: Font.DemiBold
        }
    }
}
