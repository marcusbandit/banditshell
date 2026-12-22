pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Row {
    id: root

    property var row: Places.rowFor("iconFont")

    spacing: SettingsLook.gap

    Repeater {
        model: [["Rounded", "Rounded"], ["Outlined", "Outlined"], ["Sharp", "Sharp"]]

        delegate: PickCard {
            id: card

            required property var modelData

            readonly property string family: `Material Symbols ${card.modelData[0]}`

            width: (root.width - SettingsLook.gap * 2) / 3
            drawn: 72
            label: card.modelData[1]
            on: SettingsState.v("iconFont") === card.family
            onPicked: SettingsState.set("iconFont", card.family)

            readonly property real glyph: Math.min(40 * SettingsState.v("iconScale") / Config.defaults.font.iconScale, (card.width - 48) / 3)

            Row {
                anchors.centerIn: parent
                spacing: Math.min(24, (card.width - 24 - card.glyph * marks.count) / marks.count)

                Repeater {
                    id: marks

                    model: ["home", "chat", "notifications"]

                    delegate: Icon {
                        required property string modelData
                        required property int index

                        name: modelData
                        fill: index === 1 ? 1 : 0
                        size: card.glyph
                        font.family: card.family
                        color: card.ink
                    }
                }
            }
        }
    }
}
