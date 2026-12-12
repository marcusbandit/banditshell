pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/agent-limits.js" as Limits

Column {
    id: root

    property var services: []
    property real at: 0
    property bool narrow: false

    spacing: Appearance.padding.card * 2

    Repeater {
        model: root.services

        delegate: Column {
            id: service

            required property var modelData
            readonly property color tint: Diablo.tintOf(service.modelData.id)

            width: root.width
            spacing: Appearance.padding.normal

            Item {
                width: parent.width
                height: name.implicitHeight

                SquircleRect {
                    id: dot

                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    pill: "object"
                    color: service.tint
                }

                StyledText {
                    id: name

                    x: dot.width + Appearance.padding.small
                    text: service.modelData.name
                    font.family: Diablo.family
                    font.pixelSize: Diablo.nameSize
                    font.weight: Font.DemiBold
                }

                StyledText {
                    anchors.right: parent.right
                    anchors.baseline: name.baseline
                    visible: service.modelData.status === "out" || service.modelData.status === "near"
                    text: service.modelData.status === "out" ? "Used up" : "Nearly used up"
                    font.family: Diablo.family
                    color: service.modelData.status === "out" ? Appearance.colour.alarm : Appearance.colour.warning
                }
            }

            Repeater {
                model: service.modelData.limits

                delegate: SquircleRect {
                    id: limit

                    required property var modelData
                    readonly property real pace: Limits.paceFraction(limit.modelData.resetsAt, limit.modelData.durationMins, root.at)
                    readonly property string reset: Limits.formatReset(limit.modelData.resetsAt, root.at)
                    readonly property real inset: Appearance.padding.card

                    width: service.width
                    height: root.narrow ? figures.height + Appearance.padding.card * 3 + bar.height : figures.height + limit.inset * 2
                    radius: Appearance.rounding.normal
                    color: Appearance.colour.fill

                    HoverHandler {
                        id: over
                    }

                    Column {
                        id: figures

                        x: limit.inset
                        y: limit.inset
                        width: Math.round(Appearance.sizes.launcherWidth * 0.26)

                        StyledText {
                            width: parent.width
                            text: limit.modelData.label
                            elide: Text.ElideRight
                            font.family: Diablo.family
                            color: Appearance.colour.textDim
                        }

                        Row {
                            spacing: Appearance.padding.small

                            StyledText {
                                id: big

                                text: limit.modelData.left || `${Math.round(limit.modelData.share * 100)}%`
                                font.family: Diablo.family
                                font.pixelSize: Diablo.totalSize
                                font.weight: Font.DemiBold
                            }

                            StyledText {
                                anchors.baseline: big.baseline
                                text: "left"
                                font.family: Diablo.family
                                color: Appearance.colour.textDim
                            }
                        }
                    }

                    StyledText {
                        id: resets

                        anchors.right: parent.right
                        anchors.rightMargin: limit.inset
                        y: root.narrow ? limit.inset : Math.round((parent.height - height) / 2)
                        width: root.narrow ? implicitWidth : Math.round(Appearance.sizes.launcherWidth * 0.1)
                        horizontalAlignment: Text.AlignRight
                        text: limit.reset || (limit.modelData.left ? `${Math.round(limit.modelData.share * 100)}%` : "")
                        font.family: Diablo.family
                        color: Appearance.colour.textDim
                    }

                    PaceBar {
                        id: bar

                        x: root.narrow ? limit.inset : figures.x + figures.width + limit.inset
                        y: root.narrow ? figures.y + figures.height + limit.inset : Math.round((parent.height - height) / 2)
                        width: (root.narrow ? parent.width - limit.inset : resets.x - limit.inset) - x
                        height: 12
                        tint: service.tint
                        share: limit.modelData.share
                        pace: limit.pace
                        segments: limit.modelData.durationMins === 10080 ? 7 : 0
                        note: Limits.paceWords(Limits.paceNote(limit.modelData.share, limit.pace, limit.modelData.durationMins))
                        hovered: over.hovered
                    }
                }
            }

            StyledText {
                visible: service.modelData.balance !== ""
                text: `${service.modelData.balance} left`
                font.family: Diablo.family
                color: Appearance.colour.textDim
            }
        }
    }
}
