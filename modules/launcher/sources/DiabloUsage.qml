pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    readonly property var usage: Diablo.usage
    readonly property real pad: Appearance.padding.card

    signal closed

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

            Row {
                visible: !!root.usage
                width: parent.width

                Repeater {
                    model: root.usage ? [
                        {
                            label: "Spent today",
                            value: Logic.money(root.usage.today)
                        },
                        {
                            label: "Spent this month",
                            value: Logic.money(root.usage.month)
                        }
                    ] : []

                    delegate: Column {
                        id: total

                        required property var modelData

                        width: list.width / 2

                        StyledText {
                            text: total.modelData.value
                            font.family: Diablo.family
                            font.pixelSize: Diablo.totalSize
                            font.weight: Font.DemiBold
                        }

                        StyledText {
                            text: total.modelData.label
                            font.family: Diablo.family
                            color: Appearance.colour.textDim
                        }
                    }
                }
            }

            Repeater {
                model: root.usage?.services ?? []

                delegate: SquircleRect {
                    id: card

                    required property var modelData
                    property int pointed: -1
                    readonly property var days: card.modelData.days
                    readonly property real most: card.days.reduce((best, d) => Math.max(best, d.value), 0)
                    readonly property var day: card.days[card.pointed] ?? null

                    width: list.width
                    height: inner.height + root.pad * 2
                    radius: Appearance.rounding.large
                    cornerPower: 4.2
                    color: Appearance.colour.fill

                    Column {
                        id: inner

                        x: root.pad
                        y: root.pad
                        width: parent.width - root.pad * 2
                        spacing: Appearance.padding.normal

                        Item {
                            width: parent.width
                            height: name.implicitHeight

                            StyledText {
                                id: name

                                text: card.modelData.name
                                font.family: Diablo.family
                                font.pixelSize: Diablo.nameSize
                                font.weight: Font.DemiBold
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Appearance.padding.small
                                visible: card.modelData.status !== "ok"

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: card.modelData.status === "out" ? "error" : "warning"
                                    size: Appearance.icon.small
                                    color: card.modelData.status === "out" ? Appearance.colour.alarm : Appearance.colour.warning
                                }

                                StyledText {
                                    text: card.modelData.status === "out" ? "Used up" : "Nearly used up"
                                    font.family: Diablo.family
                                    color: card.modelData.status === "out" ? Appearance.colour.alarm : Appearance.colour.warning
                                }
                            }
                        }

                        Item {
                            width: parent.width
                            height: hero.implicitHeight

                            StyledText {
                                id: hero

                                text: card.modelData.hero
                                font.family: Diablo.family
                                font.pixelSize: Diablo.heroSize
                                font.weight: Font.DemiBold
                            }

                            StyledText {
                                anchors.left: hero.right
                                anchors.leftMargin: Appearance.padding.small
                                anchors.baseline: hero.baseline
                                text: card.modelData.heroNote
                                font.family: Diablo.family
                                color: Appearance.colour.textDim
                            }

                            StyledText {
                                anchors.right: parent.right
                                anchors.baseline: hero.baseline
                                text: card.modelData.side || card.modelData.left
                                font.family: Diablo.family
                                color: Appearance.colour.textDim
                            }
                        }

                        Repeater {
                            model: card.modelData.limits

                            delegate: Column {
                                id: limit

                                required property var modelData

                                width: inner.width
                                spacing: Appearance.padding.small

                                SquircleRect {
                                    width: parent.width
                                    height: 8
                                    pill: "object"
                                    color: Appearance.colour.fillStrong

                                    SquircleRect {
                                        width: Math.max(8, parent.width * limit.modelData.fraction)
                                        height: parent.height
                                        pill: "object"
                                        color: limit.modelData.fraction >= 0.95 ? Appearance.colour.alarm : limit.modelData.fraction >= 0.8 ? Appearance.colour.warning : Appearance.colour.accent
                                    }
                                }

                                StyledText {
                                    width: parent.width
                                    text: limit.modelData.hero && limit.modelData.resets ? limit.modelData.resets.replace("resets", "Resets") : [`${limit.modelData.label}: ${limit.modelData.shown}`, limit.modelData.resets].filter(Boolean).join(", ")
                                    font.family: Diablo.family
                                    wrapMode: Text.Wrap
                                    color: Appearance.colour.textDim
                                }
                            }
                        }

                        Item {
                            id: chart

                            readonly property real step: card.days.length ? width / card.days.length : 0

                            visible: card.most > 0
                            width: parent.width
                            height: Math.round(Diablo.readSize * 2)

                            Repeater {
                                model: card.days

                                delegate: SquircleRect {
                                    id: column

                                    required property var modelData
                                    required property int index

                                    x: column.index * chart.step
                                    y: chart.height - height
                                    width: Math.max(2, Math.min(24, chart.step - 4))
                                    height: column.modelData.value > 0 ? Math.max(4, chart.height * column.modelData.value / card.most) : 2
                                    radius: 0
                                    topLeftRadius: Math.min(4, height / 2)
                                    topRightRadius: Math.min(4, height / 2)
                                    color: column.modelData.value <= 0 ? Appearance.colour.fillStrong : card.pointed === column.index ? Appearance.colour.text : Appearance.colour.accent
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.topMargin: -Appearance.padding.normal
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                                onPositionChanged: mouse => card.pointed = Math.max(0, Math.min(card.days.length - 1, Math.floor(mouse.x / chart.step)))
                                onExited: card.pointed = -1
                            }
                        }

                        StyledText {
                            width: parent.width
                            visible: text !== ""
                            text: card.day ? `${Logic.dayName(card.day.day, card.days[card.days.length - 1].day)}: ${card.day.shown}` : [card.modelData.facts, card.modelData.side ? card.modelData.left : ""].filter(Boolean).join(" · ")
                            font.family: Diablo.family
                            elide: Text.ElideRight
                            color: card.day ? Appearance.colour.text : Appearance.colour.textDim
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
}
