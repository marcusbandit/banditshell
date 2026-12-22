pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

StagePart {
    id: root

    readonly property real gap: Math.max(6, Appearance.sizes.gap)
    readonly property real wide: Math.min(560, root.stage.width * 0.2)
    readonly property bool painted: SettingsState.v("pushBorders") && SettingsState.v("sourceEdits")

    part: "windows"
    x: root.stage.railEdge + root.gap + Appearance.padding.card
    y: root.stage.inset + root.gap + Appearance.padding.card
    width: root.wide * 1.7 + root.gap
    height: root.stage.height - root.stage.inset * 2 - (root.gap + Appearance.padding.card) * 2

    Repeater {
        model: [[0, 0, 1, 1], [1, 0, 0.7, 0.46]]

        delegate: SquircleRect {
            id: pane

            required property var modelData
            required property int index

            readonly property var app: root.stage.apps[pane.index] ?? null
            readonly property bool front: pane.index === 0

            x: pane.modelData[0] * (root.wide + root.gap)
            width: root.wide * pane.modelData[2]
            height: root.height * pane.modelData[3]
            radius: Appearance.rounding.base
            cornerPower: Appearance.rounding.power
            color: Appearance.colour.surfaceSolid
            stroke: root.painted ? (pane.front ? Appearance.colour.textDim : Appearance.colour.textGhost) : Appearance.colour.separator
            strokeWidth: root.painted ? 2 : 1

            AppMark {
                id: mark

                x: Appearance.padding.card
                y: Appearance.padding.card
                size: Appearance.font.iconSize
                spec: pane.app ? AppIcons.markFor(pane.app.id, "colour") : ""
                color: Appearance.colour.textDim
            }

            StageText {
                x: mark.x + mark.size + Appearance.padding.small
                anchors.verticalCenter: mark.verticalCenter
                text: pane.app?.name ?? ""
                color: Appearance.colour.textDim
            }

            Column {
                x: Appearance.padding.card
                y: mark.y + mark.height + Appearance.padding.large
                width: parent.width - x * 2
                spacing: Appearance.padding.card

                Repeater {
                    model: Math.max(0, Math.floor((pane.height - 110) / 27))

                    delegate: SquircleRect {
                        required property int index

                        width: parent.width * [0.6, 0.82, 0.44, 0.71, 0.66, 0.3, 0][(index + pane.index * 3) % 7]
                        height: 11
                        pill: "object"
                        color: Appearance.colour.fill
                    }
                }
            }
        }
    }
}
