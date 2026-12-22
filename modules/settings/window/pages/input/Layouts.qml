pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

Item {
    id: root

    readonly property var row: Places.rowFor("w:kbLayouts")
    readonly property var list: SettingsState.kbLayouts
    readonly property int columns: Math.max(2, Math.floor((root.width + SettingsLook.gap) / (150 + SettingsLook.gap)))
    readonly property real share: (root.width - (root.columns - 1) * SettingsLook.gap) / root.columns

    function lead(index: int): void {
        const next = root.list.slice();
        next.unshift(next.splice(index, 1)[0]);
        SettingsState.setLayouts(next);
    }

    function remove(index: int): void {
        const was = root.list;
        const next = was.slice();
        const gone = next.splice(index, 1)[0];
        if (SettingsState.setLayouts(next))
            SettingsView.drop(`${Catalogue.sentence(gone.name)} removed`, "keyboard", {
                label: "Undo",
                run: () => SettingsState.setLayouts(was)
            });
    }

    function offer(): void {
        const free = SettingsState.layoutPool.filter(p => !root.list.some(l => l.code === p[1])).sort((a, b) => a[0].localeCompare(b[0]));
        SettingsView.askMenu(adder, free.map(p => ({
                        icon: "add",
                        label: Catalogue.sentence(p[0]),
                        run: () => SettingsState.setLayouts(root.list.concat([
                                {
                                    name: p[0],
                                    code: p[1]
                                }
                            ]))
                    })), -1);
    }

    width: parent ? parent.width : 0
    height: 30 + SettingsLook.gap + tiles.height

    StyledText {
        id: title

        height: 30
        verticalAlignment: Text.AlignVCenter
        text: "Layouts"
        font.weight: Font.DemiBold
    }

    StyledText {
        x: title.implicitWidth + Appearance.padding.large
        width: root.width - x
        height: 30
        visible: root.list.length > 1
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        text: Catalogue.sentence(SettingsState.layoutSwitchNote)
        elide: Text.ElideRight
        color: Appearance.colour.textDim
    }

    Flow {
        id: tiles

        y: 30 + SettingsLook.gap
        width: root.width
        spacing: SettingsLook.gap

        Repeater {
            model: root.list

            delegate: LayoutTile {
                id: tile

                required property var modelData
                required property int index

                width: root.share
                code: tile.modelData.code.replace(/\(.*\)$/, "")
                text: Catalogue.sentence(tile.modelData.name)
                on: tile.index === 0
                removable: root.list.length > 1
                onChosen: if (tile.index > 0)
                    root.lead(tile.index)
                onRemoved: root.remove(tile.index)
            }
        }

        LayoutTile {
            id: adder

            width: root.share
            icon: "add"
            text: "Add"
            onChosen: root.offer()
        }
    }
}
