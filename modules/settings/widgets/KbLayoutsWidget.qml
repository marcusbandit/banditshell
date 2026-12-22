pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

Column {
    id: root

    property var row: ({})

    readonly property var list: SettingsState.kbLayouts
    readonly property var pool: SettingsState.layoutPool

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    function save(next: var): bool {
        return SettingsState.setLayouts(next);
    }

    Repeater {
        id: layouts

        model: root.list

        delegate: SettingsRowFrame {
            id: lay

            required property var modelData
            required property int index

            width: root.width
            card: true
            joinedAbove: lay.index > 0
            joinedBelow: true
            looseAbove: lay.index > 0 && (layouts.itemAt(lay.index - 1)?.loose ?? false)
            looseBelow: lay.index < layouts.count - 1 ? (layouts.itemAt(lay.index + 1)?.loose ?? false) : adder.loose
            interactive: false
            label: Catalogue.sentence(lay.modelData.name)
            detail: lay.index ? SettingsState.layoutSwitchNote : "leads"
            onPointed: SettingsView.hovered = root.row
            lead: Component {
                KeyCaps {
                    combo: lay.modelData.code
                }
            }

            SettingsTool {
                anchors.verticalCenter: parent.verticalCenter
                visible: lay.index > 0
                icon: "vertical_align_top"
                tip: "lead with it"
                onClicked: {
                    const next = root.list.slice();
                    const first = next[0];
                    next[0] = next[lay.index];
                    next[lay.index] = first;
                    if (root.save(next))
                        SettingsView.drop(`${next[0].name} leads now`, "keyboard");
                }
            }

            SettingsTool {
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                tip: "drop it"
                enabled: root.list.length > 1
                onClicked: {
                    const next = root.list.slice();
                    const gone = next.splice(lay.index, 1)[0];
                    const at = lay.index;
                    if (root.save(next))
                        SettingsView.drop(`dropped ${gone.name}`, "keyboard", {
                            label: "Undo",
                            run: () => {
                                const back = root.list.slice();
                                back.splice(at, 0, gone);
                                root.save(back);
                            }
                        });
                }
            }
        }
    }

    SettingsRowFrame {
        id: adder

        width: root.width
        card: true
        joinedAbove: layouts.count > 0
        looseAbove: layouts.count > 0 && (layouts.itemAt(layouts.count - 1)?.loose ?? false)
        interactive: false
        icon: "add"
        label: "Add a layout"
        onPointed: SettingsView.hovered = root.row

        SettingsButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "Add"
            onClicked: {
                const next = root.pool.find(p => !root.list.some(l => l.code === p[1]));
                if (next)
                    root.save(root.list.concat([{
                            name: next[0],
                            code: next[1]
                        }]));
            }
        }
    }
}
