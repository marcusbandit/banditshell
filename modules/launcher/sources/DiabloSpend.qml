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
    property bool byTime: false

    readonly property bool tokens: root.metric === "tokens"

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

        DiabloChart {
            visible: root.view.chart.points.length > 0 && (root.view.chart.peak > 0 || root.view.total <= 0 || root.view.unplaced > 0)
            width: root.narrow ? root.width : root.width - ranking.width - Appearance.padding.card * 2
            height: root.narrow ? implicitHeight : Math.max(implicitHeight, ranking.height)
            chart: root.view.chart
            metric: root.metric
            title: root.view.hourly ? root.tokens ? "Tokens each hour" : "Spent each hour" : root.tokens ? "Tokens each day" : "Spent each day"
            note: root.view.unplaced > 0 ? `${Logic.exact(root.view.unplaced, root.metric)} not shown, ${root.view.hourly ? "hour" : "day"} unknown` : ""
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

                Accessible.name: "Breakdown"

                anchors.right: parent.right
                fit: true
                family: Diablo.family
                options: ["Model", root.view.hourly ? "Hour" : "Day"]
                current: root.byTime ? 1 : 0
                onPicked: index => root.byTime = index === 1
            }
        }

        Repeater {
            model: root.byTime ? root.view.slots.filter(slot => slot.total > 0).reverse() : root.view.models

            delegate: Item {
                id: row

                required property var modelData
                readonly property var parts: row.modelData.parts ?? null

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

                    visible: !row.parts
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
                    text: row.modelData.name
                    font.family: Diablo.family
                }

                Row {
                    id: numbers

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: row.parts ? row.parts.map(p => `${p.name} ${Logic.figure(p.value, root.metric)}`).concat([Logic.figure(row.modelData.total, root.metric)]) : [row.modelData.calls > 0 ? Logic.plural(row.modelData.calls, "call") : "", Logic.shareText(row.modelData.share), root.tokens ? Logic.amount(row.modelData.tokens) : row.modelData.cost === null ? "-" : Logic.money(row.modelData.cost)]

                        delegate: StyledText {
                            required property string modelData
                            required property int index
                            readonly property bool last: index === (row.parts ? row.parts.length : 2)

                            visible: last || !root.narrow
                            width: row.parts && !last ? implicitWidth + Appearance.padding.card * 2 : Math.round(Appearance.sizes.launcherWidth * 0.13)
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
}
