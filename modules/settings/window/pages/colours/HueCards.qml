pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Row {
    id: root

    property var row: Places.rowFor("hues")

    readonly property var marks: [["wifi", Appearance.hue.network], ["bluetooth", Appearance.hue.bluetooth], ["volume_up", Appearance.hue.sound]]

    spacing: SettingsLook.gap

    Repeater {
        model: [["off", "Off"], ["panels", "In panels"], ["everywhere", "Everywhere"]]

        delegate: PickCard {
            id: card

            required property var modelData

            readonly property string mode: card.modelData[0]

            width: (root.width - SettingsLook.gap * 2) / 3
            drawn: 116
            label: card.modelData[1]
            on: SettingsState.v("hues") === card.mode
            onPicked: SettingsState.set("hues", card.mode)

            component Stack: SquircleRect {
                id: stack

                property bool hued: false
                property bool worded: false

                height: parent.height
                radius: Appearance.rounding.normal - 4
                color: Appearance.colour.surfaceSolid
                stroke: SettingsLook.line
                strokeWidth: 1

                Repeater {
                    model: root.marks

                    delegate: Item {
                        id: line

                        required property var modelData
                        required property int index

                        y: 6 + line.index * (height + 0.5)
                        width: stack.width
                        height: (stack.height - 13) / 3

                        Icon {
                            id: mark

                            x: stack.worded ? 10 : (line.width - width) / 2
                            anchors.verticalCenter: parent.verticalCenter
                            name: line.modelData[0]
                            fill: 1
                            size: 22
                            color: stack.hued ? line.modelData[1] : Appearance.colour.text
                        }

                        SquircleRect {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: stack.worded
                            x: mark.x + mark.width + 8
                            width: (parent.width - x - 12) * [0.75, 1, 0.6][line.index]
                            height: 6
                            pill: "place"
                            color: Appearance.colour.fillStronger
                        }
                    }
                }
            }

            Stack {
                id: rail

                width: 38
                hued: card.mode === "everywhere"
            }

            Stack {
                x: rail.width + 8
                width: parent.width - x
                hued: card.mode !== "off"
                worded: true
            }
        }
    }
}
