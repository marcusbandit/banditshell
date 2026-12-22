pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window
import "../../../places.js" as Places

Column {
    id: root

    property var row: Places.rowFor("scheme")

    readonly property bool auto: SettingsState.v("scheme") === "auto"

    spacing: SettingsLook.gap

    Row {
        spacing: SettingsLook.gap

        Repeater {
            model: [["light", "Light"], ["dark", "Dark"], ["auto", "Auto"]]

            delegate: PickCard {
                id: card

                required property var modelData

                readonly property string mode: card.modelData[0]

                width: (root.width - SettingsLook.gap * 2) / 3
                drawn: Math.round((card.width - card.inset * 2) * 0.62)
                label: card.modelData[1]
                on: SettingsState.v("scheme") === card.mode
                onPicked: SettingsState.set("scheme", card.mode)

                ShellSample {
                    anchors.fill: parent
                    light: card.mode !== "dark"
                    named: SettingsState.v(light ? "lightTheme" : "darkTheme") || ThemeSwitcher.neutral
                }

                Item {
                    anchors.right: parent.right
                    width: parent.width / 2
                    height: parent.height
                    clip: true
                    visible: card.mode === "auto"

                    Loader {
                        x: -parent.width
                        width: parent.width * 2
                        height: parent.height
                        active: card.mode === "auto"

                        sourceComponent: ShellSample {
                            light: false
                            named: SettingsState.v("darkTheme") || ThemeSwitcher.neutral
                        }
                    }
                }
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.auto || DarkMode.appsDisagree
        card: true
        interactive: root.auto
        icon: root.auto ? "schedule" : "apps"
        label: {
            const said = SettingsState.schemeDetail.split(" · ")[0];
            return said.charAt(0).toUpperCase() + said.slice(1);
        }
        onActivated: SettingsActions.run("nightSchedule", root.row, root)

        Icon {
            visible: root.auto
            name: "chevron_right"
            color: Appearance.colour.textDim
        }
    }
}
