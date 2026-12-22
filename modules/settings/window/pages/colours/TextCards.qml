pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Grid {
    id: root

    property var row: Places.rowFor("fontBase")

    readonly property bool larger: SettingsState.v("largerText")
    readonly property real tile: (root.width - (root.columns - 1) * root.spacing) / root.columns

    columns: root.width >= 560 ? 4 : 2
    spacing: SettingsLook.gap

    function pick(base: real): void {
        if (base === SettingsState.largerBase)
            return SettingsState.set("largerText", true);
        if (root.larger)
            SettingsState.set("largerText", false);
        SettingsState.set("fontBase", base);
    }

    Repeater {
        model: [[8, "Small"], [9, "Normal"], [10, "Large"], [SettingsState.largerBase, "Largest"]]

        delegate: PickCard {
            id: card

            required property var modelData

            readonly property real base: card.modelData[0]
            readonly property real type: Math.round(card.base * Config.values.font.scale[0])

            width: root.tile
            drawn: 84
            label: card.modelData[1]
            on: Appearance.fontBase === card.base
            onPicked: root.pick(card.base)

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                spacing: 6

                Repeater {
                    model: [["wifi", "Wi-Fi"], ["bluetooth", "Bluetooth"]]

                    delegate: Item {
                        id: line

                        required property var modelData

                        width: parent.width
                        height: 36

                        Icon {
                            id: mark

                            x: 6
                            anchors.verticalCenter: parent.verticalCenter
                            name: line.modelData[0]
                            fill: 1
                            size: Math.round(card.type * SettingsState.v("iconScale"))
                            color: card.ink
                        }

                        StyledText {
                            Accessible.ignored: true
                            x: mark.x + mark.width + 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - x
                            text: line.modelData[1]
                            elide: Text.ElideRight
                            font.pixelSize: card.type
                            color: card.ink
                        }
                    }
                }
            }
        }
    }
}
