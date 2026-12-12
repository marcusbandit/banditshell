pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/agent-limits.js" as Limits
import "../../../services/diablo.js" as Logic

Item {
    id: root

    readonly property var usage: Diablo.usage
    readonly property real pad: Appearance.padding.card

    signal closed

    function tintOf(service: var): color {
        if (service.status === "out")
            return Appearance.colour.alarm;
        if (service.status !== "ok")
            return Appearance.colour.warning;
        return service.id === "claude" ? Appearance.colour.providerClaude : Appearance.colour.text;
    }

    Flickable {
        id: scroller

        anchors.fill: parent
        contentHeight: list.height + root.pad
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        clip: true

        WheelStep {
            flick: scroller
        }

        Column {
            id: list

            width: scroller.width - bar.width
            spacing: Appearance.padding.card

            Item {
                width: parent.width
                height: Math.max(heading.implicitHeight, shut.height)

                StyledText {
                    id: heading

                    anchors.verticalCenter: parent.verticalCenter
                    text: "Usage"
                    font.family: Diablo.family
                    font.pixelSize: Diablo.readSize
                    font.weight: Font.DemiBold
                }

                Button {
                    id: shut

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    style: "bare"
                    size: 0
                    icon: "close"
                    onClicked: root.closed()
                }
            }

            Column {
                visible: !!root.usage
                width: parent.width
                spacing: Appearance.padding.hair

                Line {
                    width: parent.width
                    label: "Spent today"
                    value: Logic.money(root.usage?.today ?? 0)
                }

                Line {
                    width: parent.width
                    label: "Spent this month"
                    value: Logic.money(root.usage?.month ?? 0)
                }
            }

            Repeater {
                model: root.usage?.services ?? []

                delegate: Column {
                    id: service

                    required property var modelData
                    property int pointed: -1
                    readonly property color tint: root.tintOf(service.modelData)
                    readonly property var days: service.modelData.days
                    readonly property real most: service.days.reduce((best, d) => Math.max(best, d.value), 0)
                    readonly property var day: service.days[service.pointed] ?? null

                    width: list.width
                    topPadding: Appearance.padding.normal
                    spacing: Appearance.padding.normal

                    Item {
                        width: parent.width
                        height: name.implicitHeight

                        SquircleRect {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(Appearance.padding.small * 0.75)
                            height: width
                            pill: "object"
                            color: service.tint
                        }

                        StyledText {
                            id: name

                            x: Appearance.padding.normal
                            text: service.modelData.name
                            font.family: Diablo.family
                            font.pixelSize: Diablo.nameSize
                            font.weight: Font.DemiBold
                        }

                        StyledText {
                            anchors.right: parent.right
                            anchors.baseline: name.baseline
                            visible: service.modelData.status !== "ok"
                            text: service.modelData.status === "out" ? "Used up" : "Nearly used up"
                            font.family: Diablo.family
                            color: service.tint
                        }
                    }

                    Repeater {
                        model: service.modelData.limits

                        delegate: Column {
                            id: limit

                            required property var modelData
                            readonly property real pace: Limits.paceFraction(limit.modelData.resetsAt, limit.modelData.durationMins, root.usage.at)

                            width: service.width
                            spacing: Appearance.padding.hair

                            HoverHandler {
                                id: limitHover
                            }

                            Line {
                                width: parent.width
                                label: limit.modelData.label
                                value: `${Math.round(limit.modelData.share * 100)}%`
                                note: limit.modelData.note || Limits.formatReset(limit.modelData.resetsAt, root.usage.at)
                            }

                            PaceBar {
                                width: parent.width
                                tint: service.tint
                                share: limit.modelData.share
                                pace: limit.pace
                                note: Limits.paceWords(Limits.paceNote(limit.modelData.share, limit.pace, limit.modelData.durationMins))
                                hovered: limitHover.hovered
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: Appearance.padding.hair

                        Repeater {
                            model: service.modelData.rows

                            delegate: Line {
                                required property var modelData
                                required property int index
                                readonly property var day: index === 0 ? service.day : null

                                width: service.width
                                label: day ? Logic.dayName(day.day, service.days[service.days.length - 1].day) : modelData.label
                                value: day ? day.shown : modelData.value
                                note: day ? day.note : modelData.note
                            }
                        }
                    }

                    Item {
                        id: chart

                        readonly property real step: service.days.length ? (width + 3) / service.days.length : 0

                        visible: service.most > 0
                        width: parent.width
                        height: Diablo.nameSize

                        Repeater {
                            model: service.days

                            delegate: SquircleRect {
                                id: column

                                required property var modelData
                                required property int index

                                x: column.index * chart.step
                                y: chart.height - height
                                width: Math.max(2, chart.step - 3)
                                height: column.modelData.value > 0 ? Math.max(4, chart.height * column.modelData.value / service.most) : 2
                                radius: Math.min(2, height / 2)
                                color: column.modelData.value <= 0 ? Appearance.colour.fill : Qt.alpha(service.tint, service.pointed === column.index ? 1 : 0.5)
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.topMargin: -Appearance.padding.normal
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                            onPositionChanged: mouse => service.pointed = Math.max(0, Math.min(service.days.length - 1, Math.floor(mouse.x / chart.step)))
                            onExited: service.pointed = -1
                        }
                    }
                }
            }

            StyledText {
                width: parent.width
                visible: !!root.usage?.free.length
                text: `Free: ${root.usage?.free.join(", ") ?? ""}`
                font.family: Diablo.family
                wrapMode: Text.Wrap
                color: Appearance.colour.textDim
            }

            DiabloDots {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !root.usage && Diablo.online
                running: visible
                dot: 7
                colour: Appearance.colour.textDim
            }
        }
    }

    ScrollBar {
        id: bar

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        flick: scroller
    }

    component Line: Item {
        id: line

        property string label: ""
        property string value: ""
        property string note: ""

        height: amount.implicitHeight

        StyledText {
            anchors.baseline: amount.baseline
            width: amount.x - Appearance.padding.normal
            text: line.label
            elide: Text.ElideRight
            font.family: Diablo.family
            color: Appearance.colour.textDim
        }

        StyledText {
            id: amount

            anchors.right: extra.left
            anchors.rightMargin: line.note ? Appearance.padding.normal : 0
            text: line.value
            font.family: Diablo.family
            font.weight: Font.DemiBold
        }

        StyledText {
            id: extra

            anchors.right: parent.right
            anchors.baseline: amount.baseline
            text: line.note
            font.family: Diablo.family
            color: Appearance.colour.textFaint
        }
    }
}
