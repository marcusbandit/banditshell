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
            bands: [],
            peak: 0
        })
    property string metric: "cost"
    property string title: ""
    property int pointed: -1

    readonly property int dot: 10
    readonly property var points: root.chart.points
    readonly property var point: root.points[root.pointed] ?? null
    readonly property var marks: Logic.axisMarks(root.chart.peak, root.metric)
    readonly property real ceiling: root.marks[root.marks.length - 1]?.value ?? 1
    readonly property var bands: Logic.stackHeights(root.chart, root.ceiling, plot.height)
    readonly property real gutter: Math.ceil(widest.advanceWidth) + Appearance.padding.normal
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
        visible: root.chart.peak <= 0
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

                y: Math.round(plot.height * (1 - mark.modelData.value / root.ceiling))
                width: plot.width
                height: Appearance.stroke.line
                color: Appearance.colour.separator

                StyledText {
                    anchors.right: parent.left
                    anchors.rightMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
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

        Repeater {
            model: root.bands

            delegate: Shape {
                id: band

                required property var modelData
                readonly property color tint: Diablo.tintOf(band.modelData.id)
                readonly property var edge: root.along(band.modelData.to)

                width: plot.width
                height: plot.height
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: -1
                    fillColor: Qt.alpha(band.tint, 0.22)

                    PathPolyline {
                        path: band.edge.concat(root.along(band.modelData.from).reverse())
                    }
                }

                ShapePath {
                    strokeWidth: 2
                    strokeColor: band.tint
                    fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin
                    capStyle: ShapePath.RoundCap

                    PathMultiline {
                        paths: band.modelData.runs.map(run => run.map(i => band.edge[i]))
                    }
                }
            }
        }

        Repeater {
            model: root.point ? root.bands.filter(band => root.point.parts.some(p => p.id === band.id)) : []

            delegate: SquircleRect {
                required property var modelData

                x: plot.width * (root.point?.x ?? 0) - width / 2
                y: plot.height - (modelData.to[root.pointed] ?? 0) - height / 2
                width: root.dot
                height: root.dot
                pill: "object"
                color: Diablo.tintOf(modelData.id)
                stroke: Appearance.colour.surfaceSolid
                strokeWidth: 2
            }
        }

        MouseArea {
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
            width: Math.round(Appearance.sizes.launcherWidth * 0.24)

            Cells {
                width: parent.width
                label: root.point?.name ?? ""
                value: Logic.figure(root.point?.total ?? 0, root.metric)
                strong: true
            }

            Repeater {
                model: (root.point?.parts ?? []).slice().sort((a, b) => b.value - a.value)

                delegate: Cells {
                    required property var modelData

                    width: tip.width
                    label: modelData.name
                    value: Logic.figure(modelData.value, root.metric)
                    tint: Diablo.tintOf(modelData.id)
                }
            }
        }
    }

    function along(heights: var): var {
        return root.points.map((p, i) => Qt.point(plot.width * p.x, plot.height - (heights[i] ?? 0)));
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
