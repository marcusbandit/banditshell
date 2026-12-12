pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Column {
    id: root

    property var view: ({})
    property string metric: "cost"
    property bool narrow: false
    property bool byDay: false

    readonly property bool tokens: root.metric === "tokens"
    readonly property string today: root.view.days[root.view.days.length - 1]?.day ?? ""

    spacing: Appearance.padding.card * 2

    Grid {
        width: parent.width
        columns: root.narrow ? 1 : 2
        columnSpacing: Appearance.padding.card * 2
        rowSpacing: Appearance.padding.card * 2

        Column {
            id: ranking

            width: root.narrow ? root.width : Math.round(root.width * 0.32)
            spacing: Appearance.padding.card

            Column {
                width: parent.width

                StyledText {
                    visible: root.tokens || root.view.total > 0 || root.view.plan <= 0
                    text: Logic.figure(root.view.total, root.metric)
                    font.family: Diablo.family
                    font.pixelSize: Diablo.totalSize
                    font.weight: Font.DemiBold
                }

                StyledText {
                    visible: !root.tokens && root.view.plan > 0
                    text: `${root.view.total > 0 ? "+ " : ""}${Logic.monthly(root.view.plan)}`
                    font.family: Diablo.family
                    font.pixelSize: Diablo.readSize
                    font.weight: Font.DemiBold
                }

                StyledText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: Logic.plural(root.view.calls, "call")
                    font.family: Diablo.family
                    color: Appearance.colour.textDim
                }
            }

            Repeater {
                model: root.view.services

                delegate: Column {
                    id: service

                    required property var modelData
                    readonly property real amount: (root.tokens ? service.modelData.tokens : service.modelData.cost) || 0

                    width: ranking.width

                    Item {
                        width: parent.width
                        height: name.implicitHeight

                        SquircleRect {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            pill: "object"
                            color: Diablo.tintOf(service.modelData.id)
                        }

                        StyledText {
                            id: name

                            x: 8 + Appearance.padding.small
                            width: value.x - x - Appearance.padding.small
                            elide: Text.ElideRight
                            text: service.modelData.name
                            font.family: Diablo.family
                        }

                        StyledText {
                            id: value

                            anchors.right: parent.right
                            text: service.modelData.flat && !root.tokens ? Logic.monthly(service.modelData.plan) : service.amount > 0 ? Logic.figure(service.amount, root.metric) : "-"
                            font.family: Diablo.family
                            font.weight: Font.DemiBold
                        }
                    }

                    StyledText {
                        x: 8 + Appearance.padding.small
                        width: parent.width - x
                        elide: Text.ElideRight
                        text: [service.amount > 0 ? Logic.shareText(service.modelData.share) : "", service.modelData.counts].filter(Boolean).join(" · ")
                        font.family: Diablo.family
                        font.pixelSize: Appearance.font.size.small
                        color: Appearance.colour.textDim
                    }
                }
            }
        }

        Item {
            id: chart

            property int pointed: -1
            readonly property var day: root.view.days[chart.pointed] ?? null
            readonly property real gutter: Math.round(Appearance.sizes.launcherWidth * 0.07)
            readonly property real room: width - chart.gutter
            readonly property real step: root.view.days.length ? chart.room / root.view.days.length : 0
            readonly property real plotTop: heading.height + Appearance.padding.card
            readonly property real plotHeight: Math.round(Diablo.totalSize * 5)
            readonly property int every: Math.max(1, Math.ceil(root.view.days.length / Math.max(1, Math.floor(chart.room / (Diablo.readSize * 4)))))

            width: root.narrow ? root.width : root.width - ranking.width - Appearance.padding.card * 2
            height: chart.plotTop + chart.plotHeight + Diablo.readSize * 1.5

            StyledText {
                id: heading

                text: root.tokens ? "Daily tokens" : root.view.plan > 0 ? "Daily pay as you go" : "Daily cost"
                font.family: Diablo.family
                font.weight: Font.DemiBold
            }

            Repeater {
                model: root.view.peak > 0 ? 3 : 0

                delegate: Item {
                    id: line

                    required property int index
                    readonly property real part: line.index / 2

                    y: chart.plotTop + chart.plotHeight * (1 - line.part)
                    width: chart.width

                    StyledText {
                        anchors.verticalCenter: parent.top
                        width: chart.gutter - Appearance.padding.small
                        horizontalAlignment: Text.AlignRight
                        text: line.part > 0 ? Logic.figure(root.view.peak * line.part, root.metric) : "0"
                        font.family: Diablo.family
                        font.pixelSize: Appearance.font.size.small
                        color: Appearance.colour.textFaint
                    }

                    Rectangle {
                        x: chart.gutter
                        width: chart.room
                        height: Appearance.stroke.line
                        color: Appearance.colour.separator
                    }
                }
            }

            StyledText {
                visible: root.view.peak <= 0
                x: (chart.width - width) / 2
                y: chart.plotTop + (chart.plotHeight - height) / 2
                text: "Nothing yet"
                font.family: Diablo.family
                color: Appearance.colour.textDim
            }

            Repeater {
                model: root.view.days

                delegate: Item {
                    id: column

                    required property var modelData
                    required property int index

                    x: chart.gutter + column.index * chart.step
                    y: chart.plotTop
                    width: chart.step
                    height: chart.plotHeight

                    Column {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.max(2, Math.min(28, chart.step - Math.max(2, chart.step * 0.25)))
                        spacing: 2
                        opacity: chart.pointed < 0 || chart.pointed === column.index ? 1 : 0.4

                        Repeater {
                            model: column.modelData.parts.slice().reverse()

                            delegate: SquircleRect {
                                required property var modelData
                                required property int index

                                width: parent?.width ?? 0
                                height: Math.max(2, chart.plotHeight * modelData.value / root.view.peak - 2)
                                radius: 0
                                topLeftRadius: index === 0 ? Math.min(4, height / 2, width / 2) : 0
                                topRightRadius: topLeftRadius
                                color: Diablo.tintOf(modelData.id)
                            }
                        }
                    }

                    StyledText {
                        visible: (root.view.days.length - 1 - column.index) % chart.every === 0
                        anchors.top: parent.bottom
                        anchors.topMargin: Appearance.padding.small
                        x: Math.min((parent.width - width) / 2, chart.width - column.x - width)
                        text: Logic.dayName(column.modelData.day, root.today, root.view.days.length)
                        font.family: Diablo.family
                        font.pixelSize: Appearance.font.size.small
                        color: Appearance.colour.textFaint
                    }
                }
            }

            MouseArea {
                x: chart.gutter
                y: chart.plotTop
                width: chart.room
                height: chart.plotHeight
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: mouse => chart.pointed = Math.max(0, Math.min(root.view.days.length - 1, Math.floor(mouse.x / chart.step)))
                onExited: chart.pointed = -1
            }

            SquircleRect {
                visible: !!chart.day
                x: Math.max(chart.gutter, Math.min(chart.width - width, chart.gutter + (chart.pointed + 0.5) * chart.step + (chart.pointed > root.view.days.length / 2 ? -width - chart.step : chart.step)))
                y: chart.plotTop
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
                        label: chart.day ? Logic.dayName(chart.day.day, root.today, root.view.days.length) : ""
                        value: chart.day ? Logic.figure(chart.day.total, root.metric) : ""
                        strong: true
                    }

                    Repeater {
                        model: chart.day?.parts ?? []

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
        }
    }

    Column {
        id: breakdown

        width: parent.width
        spacing: Appearance.padding.normal

        Item {
            width: parent.width
            height: split.height

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Breakdown"
                font.family: Diablo.family
                font.weight: Font.DemiBold
            }

            Segments {
                id: split

                anchors.right: parent.right
                fit: true
                family: Diablo.family
                options: ["Model", "Day"]
                current: root.byDay ? 1 : 0
                onPicked: index => root.byDay = index === 1
            }
        }

        Repeater {
            model: root.byDay ? root.view.days.slice().reverse().filter(d => d.total > 0) : root.view.models

            delegate: Item {
                id: row

                required property var modelData
                readonly property real part: root.byDay ? row.modelData.total / Math.max(root.view.peak, 1e-9) : row.modelData.share

                width: breakdown.width
                height: Math.round(Diablo.readSize * 2)

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Appearance.stroke.line
                    color: Appearance.colour.separator
                }

                SquircleRect {
                    id: mark

                    visible: !root.byDay
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    pill: "object"
                    color: Diablo.tintOf(row.modelData.id ?? "")
                }

                StyledText {
                    id: label

                    x: mark.visible ? mark.width + Appearance.padding.small : 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - numbers.width - Appearance.padding.normal
                    elide: Text.ElideRight
                    text: root.byDay ? Logic.dayName(row.modelData.day, root.today, root.view.days.length) : row.modelData.name
                    font.family: Diablo.family
                }

                Row {
                    id: numbers

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: root.byDay ? row.modelData.parts.map(p => `${p.name} ${Logic.figure(p.value, root.metric)}`).concat([Logic.figure(row.modelData.total, root.metric)]) : [Logic.plural(row.modelData.calls, "call"), Logic.shareText(row.part), root.tokens ? Logic.amount(row.modelData.tokens) : row.modelData.cost === null ? "-" : Logic.money(row.modelData.cost)]

                        delegate: StyledText {
                            required property string modelData
                            required property int index
                            readonly property bool last: index === (root.byDay ? row.modelData.parts.length : 2)

                            visible: last || !root.narrow
                            width: root.byDay && !last ? implicitWidth + Appearance.padding.card * 2 : Math.round(Appearance.sizes.launcherWidth * 0.13)
                            horizontalAlignment: Text.AlignRight
                            text: modelData
                            font.family: Diablo.family
                            font.weight: last ? Font.DemiBold : Font.Normal
                            color: last ? Appearance.colour.text : Appearance.colour.textDim
                        }
                    }
                }
            }
        }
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
