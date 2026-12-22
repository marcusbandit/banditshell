pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Row {
    id: root

    property var row: Places.rowFor("accent")

    spacing: SettingsLook.gap

    Repeater {
        model: [["dim", "Soft"], ["mid", "Normal"], ["bright", "Strong"]]

        delegate: PickCard {
            id: card

            required property var modelData

            readonly property color accent: Appearance.theme[card.modelData[0]]

            width: (root.width - SettingsLook.gap * 2) / 3
            drawn: 72
            label: card.modelData[1]
            on: SettingsState.v("accent") === card.modelData[0]
            onPicked: SettingsState.set("accent", card.modelData[0])

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.normal - 4
                color: Appearance.colour.surfaceSolid
                stroke: card.accent
                strokeWidth: 3

                SquircleRect {
                    x: 14
                    y: 16
                    width: parent.width * 0.34
                    height: 24
                    radius: 6
                    color: Qt.alpha(card.accent, Config.values.material.accentFill)

                    SquircleRect {
                        anchors.centerIn: parent
                        width: parent.width - 14
                        height: 6
                        pill: "place"
                        color: card.accent
                    }
                }

                SquircleRect {
                    x: 14
                    y: 52
                    width: parent.width * 0.6
                    height: 6
                    pill: "place"
                    color: Appearance.colour.fillStronger
                }
            }
        }
    }
}
