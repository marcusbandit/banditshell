pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window

Grid {
    id: root

    readonly property real tile: root.columns === 1 ? root.width : (root.width - SettingsLook.gap) / 2

    columns: root.width >= 560 ? 2 : 1
    spacing: SettingsLook.gap

    Repeater {
        model: [["lightTheme", true], ["darkTheme", false]]

        delegate: Column {
            id: half

            required property var modelData

            width: root.tile
            spacing: 2

            PagePane {
                width: half.width
                height: Math.round((half.width - pad * 2) * 0.56) + pad * 2
                pad: 6
                joinedBottom: true

                ShellSample {
                    anchors.fill: parent
                    light: half.modelData[1]
                    named: SettingsState.v(half.modelData[0]) || ThemeSwitcher.neutral
                }
            }

            PageRows {
                width: half.width
                joinedAbove: true
                refs: [half.modelData[0]]
            }
        }
    }
}
