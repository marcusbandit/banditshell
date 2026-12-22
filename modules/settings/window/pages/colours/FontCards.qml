pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Column {
    id: root

    property var row: Places.rowFor("font")
    property string lead: ""
    property int room: root.columns * 3

    readonly property int columns: Math.max(1, Math.round((root.width + SettingsLook.gap) / 260))
    readonly property real tile: (root.width - (root.columns - 1) * SettingsLook.gap) / root.columns
    readonly property var families: {
        const first = [root.lead, Config.defaults.font.family].filter((f, i, all) => f && all.indexOf(f) === i);
        return first.concat(SettingsState.fonts.filter(f => !first.includes(f)));
    }
    readonly property int hidden: Math.max(0, root.families.length - root.room)

    spacing: SettingsLook.gap

    Component.onCompleted: root.lead = SettingsState.v("font")

    Grid {
        columns: root.columns
        spacing: SettingsLook.gap

        Repeater {
            model: root.families.slice(0, root.room)

            delegate: PickCard {
                id: card

                required property string modelData

                Accessible.name: card.modelData
                width: root.tile
                drawn: 100
                inset: 12
                on: SettingsState.v("font") === card.modelData
                onPicked: SettingsState.set("font", card.modelData)

                component Set: Text {
                    Accessible.ignored: true
                    width: parent.width
                    font.family: card.modelData
                    color: card.ink
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    renderType: Text.NativeRendering
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 4

                    Set {
                        text: card.width < 210 ? "Tue 10:09" : "Tuesday 10:09"
                        font.pixelSize: Appearance.font.size.normal
                    }

                    Set {
                        text: card.modelData
                        font.pixelSize: Appearance.font.size.small
                        opacity: 0.7
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                    }
                }
            }
        }
    }

    SettingsButton {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.hidden > 0
        text: `Show ${Math.min(root.hidden, root.columns * 4)} more`
        onClicked: root.room += root.columns * 4
    }
}
