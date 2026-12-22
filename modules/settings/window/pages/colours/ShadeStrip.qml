pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places
import "../../../catalogue.js" as Catalogue

PagePane {
    id: root

    property var row: Places.rowFor("surface")

    readonly property bool off: !!root.row.dis(SettingsState)

    joinedBottom: true
    pad: 14
    enabled: !root.off

    HoverHandler {
        id: over
    }

    Item {
        id: words

        width: parent.width
        height: 32

        StyledText {
            id: named

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: Catalogue.sentence(root.row.label)
            font.weight: Font.DemiBold
            opacity: root.off ? Appearance.opacity.disabled : 1
        }

        ResetTool {
            x: named.x + named.width + 4
            anchors.verticalCenter: parent.verticalCenter
            keys: ["surface"]
            wanted: over.hovered
        }

        StyledText {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: Catalogue.sentence(root.off ? Catalogue.val(root.row.state, SettingsState) : Catalogue.show(root.row, SettingsState.v("surface"), SettingsState))
            color: Appearance.colour.textDim
        }
    }

    Row {
        y: words.height + 8
        spacing: 6
        opacity: root.off ? Appearance.opacity.disabled : 1

        Repeater {
            model: 7

            delegate: PickCard {
                id: card

                required property int index

                Accessible.name: Catalogue.show(root.row, card.index, SettingsState)
                width: (root.width - root.pad * 2 - 36) / 7
                drawn: 44
                inset: 5
                on: Math.round(SettingsState.v("surface")) === card.index
                onPicked: SettingsState.set("surface", card.index)

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal - 4
                    color: Appearance.glassAt(card.index, 1)
                    stroke: SettingsLook.line
                    strokeWidth: 1
                }
            }
        }
    }
}
