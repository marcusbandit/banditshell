pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window
import "../../../places.js" as Places

PagePane {
    id: root

    property var row: Places.rowFor("dropMode")

    readonly property var choices: [["move", "Moves in"], ["swap", "Swaps places"]]

    joinedTop: true
    joinedBottom: true

    Row {
        spacing: Appearance.padding.small

        Repeater {
            model: root.choices

            delegate: PickCard {
                id: card

                required property var modelData

                width: (root.width - root.pad * 2 - Appearance.padding.small) / 2
                drawn: (width - inset * 2) * 9 / 16
                label: card.modelData[1]
                on: SettingsState.v("dropMode") === card.modelData[0]
                onPicked: SettingsState.set("dropMode", card.modelData[0])

                MiniDesk {
                    anchors.fill: parent
                    scene: "drop"
                    options: ({
                            mode: card.modelData[0]
                        })
                    seen: card.on || card.hovered
                }
            }
        }
    }
}
