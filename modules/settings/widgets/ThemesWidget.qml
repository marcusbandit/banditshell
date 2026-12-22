pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window

Grid {
    id: root

    property var row: ({})

    readonly property int count: Themes.catalogue.length
    readonly property int most: Math.max(1, Math.round((root.width + root.spacing) / 250))
    readonly property real tile: (root.width - (root.columns - 1) * root.spacing) / root.columns

    width: parent ? parent.width : 0
    columns: root.count % root.most === 1 && root.most > 2 ? root.most - 1 : Math.min(root.most, Math.max(2, root.count))
    spacing: SettingsLook.gap

    function pick(name: string): void {
        if (SettingsState.v("fromWall"))
            SettingsState.set("fromWall", false);
        SettingsState.set("theme", name);
    }

    Repeater {
        model: Themes.catalogue

        delegate: PickCard {
            id: card

            required property var modelData

            width: root.tile
            drawn: Math.round((card.width - card.inset * 2) * 0.58)
            label: card.modelData.name.charAt(0).toUpperCase() + card.modelData.name.slice(1).replace(/-/g, " ")
            on: Themes.activeName === card.modelData.name
            available: ThemeSwitcher.available || card.on
            onPicked: root.pick(card.modelData.name)

            ShellSample {
                anchors.fill: parent
                named: card.modelData.name
            }
        }
    }
}
