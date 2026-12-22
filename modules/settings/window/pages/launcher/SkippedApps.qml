pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "scenes.js" as Scenes
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property var row: Places.rowFor("clipIgnore")
    readonly property bool off: !!root.row.dis(SettingsState)
    readonly property var apps: Scenes.apps(SettingsState.v("clipIgnore"))
    readonly property bool changed: SettingsState.offersReset("clipIgnore")

    function write(list: var): void {
        SettingsState.set("clipIgnore", list.join(", "));
    }

    opacity: root.off ? Appearance.opacity.disabled : 1
    enabled: !root.off

    Column {
        width: parent.width
        spacing: Appearance.padding.normal

        Item {
            width: parent.width
            height: 32

            StyledText {
                id: title

                anchors.verticalCenter: parent.verticalCenter
                text: Catalogue.labelOf(root.row)
                font.weight: Font.DemiBold
            }

            SettingsTool {
                x: title.width + 4
                anchors.verticalCenter: parent.verticalCenter
                visible: root.changed
                size: 30
                icon: "restart_alt"
                tip: "Reset"
                onClicked: SettingsState.reset("clipIgnore")
            }
        }

        Flow {
            width: parent.width
            spacing: Appearance.padding.small

            Repeater {
                model: root.apps

                delegate: SettingsChip {
                    required property string modelData

                    text: modelData
                    tip: "remove"
                    onRemoved: root.write(root.apps.filter(a => a !== modelData))
                }
            }

            SettingsField {
                id: field

                Accessible.name: "Add an app"
                width: 190
                placeholder: "Add an app"
                onCommitted: t => {
                    if (!t.trim())
                        return;
                    root.write(Scenes.apps(root.apps.concat(t).join(",")));
                    field.clear();
                }
            }
        }
    }
}
