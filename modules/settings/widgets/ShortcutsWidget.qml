pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window.pages.launcher
import "../../../services/chords.js" as Chords
import "../../../services/launcher-aliases.js" as Aliases

Column {
    id: root

    property var row: ({})

    readonly property bool aliases: root.row.list === "aliases"
    readonly property var map: root.aliases ? Config.values.launcher.aliases : Config.values.launcher.hotkeys
    property bool adding: false

    readonly property var names: Object.keys(root.map)
    readonly property var kinds: ({
            app: "App",
            command: "Command",
            file: "File"
        })

    width: parent ? parent.width : 0
    spacing: SettingsLook.gap - 4
    bottomPadding: root.aliases ? SettingsLook.gap : 0

    function kindOf(name: string): string {
        const item = root.map[name] ?? {};
        if (item.off)
            return "Off";
        return root.kinds[String(root.aliases ? item.id : name).split(":")[0]] ?? "Result";
    }

    function add(alias: string, entry: var): void {
        const id = `app:${entry.id}`;
        Config.set("launcher.aliases", Aliases.withAlias(root.map, id, alias, entry.name));
        SettingsView.drop(`${Aliases.cleanAlias(alias)} opens ${entry.name}`, "label", null);
        root.adding = false;
    }

    function toggle(name: string): void {
        const next = Object.assign({}, root.map);
        next[name] = Object.assign({}, root.map[name], {
            off: !root.map[name].off
        });
        Config.set(root.aliases ? "launcher.aliases" : "launcher.hotkeys", next);
    }

    function drop(name: string): void {
        const item = root.map[name];
        const next = Object.assign({}, root.map);
        delete next[name];
        Config.set(root.aliases ? "launcher.aliases" : "launcher.hotkeys", next);
        SettingsView.drop(root.aliases ? `${name} is no longer an alias` : `${Chords.chordText(item.chord).toLowerCase()} is free again`, root.aliases ? "label" : "keyboard", {
            label: "Undo",
            run: () => {
                const back = Object.assign({}, root.map);
                back[name] = item;
                Config.set(root.aliases ? "launcher.aliases" : "launcher.hotkeys", back);
            }
        });
    }

    StyledText {
        leftPadding: 20
        text: root.aliases ? "Aliases" : root.names.length ? "Hotkeys" : "No hotkeys yet"
        color: Appearance.colour.textDim
    }

    Shelf {
        id: shelf

        visible: root.aliases || root.names.length > 0

        Repeater {
            model: root.names

            delegate: ShelfTile {
                id: tile

                required property string modelData

                readonly property var item: root.map[tile.modelData] ?? ({})

                Accessible.role: Accessible.CheckBox
                Accessible.checkable: true
                Accessible.checked: !tile.dimmed
                Accessible.onToggleAction: root.toggle(tile.modelData)

                width: shelf.cell
                keyword: root.aliases ? tile.modelData : Chords.chordText(tile.item.chord)
                title: tile.item.label || tile.item.id || tile.modelData
                body: root.kindOf(tile.modelData)
                dimmed: !!tile.item.off
                onPressed: root.toggle(tile.modelData)
                onRemoved: root.drop(tile.modelData)
            }
        }

        ShelfTile {
            visible: root.aliases
            width: shelf.cell
            adder: true
            title: "Add an alias"
            selected: root.adding
            onPressed: root.adding = !root.adding
        }
    }

    Loader {
        active: root.aliases && root.adding
        visible: active
        width: root.width

        sourceComponent: EditorPane {
            id: form

            readonly property string holder: Aliases.aliasHolder(root.map, word.draft, "", null)
            readonly property bool ready: word.draft.trim() !== "" && !form.holder

            SettingsField {
                id: word

                property string kept: ""

                Accessible.name: "Alias"
                text: word.kept
                onCommitted: chosen => word.kept = chosen
                width: form.inner
                placeholder: "Alias"
                mono: true
                alarm: form.holder !== ""
                Component.onCompleted: take()
            }

            StyledText {
                visible: form.holder !== ""
                text: `Taken by ${form.holder}`
                color: Appearance.colour.alarm
            }

            AppPicker {
                x: -Appearance.padding.normal
                width: form.inner + Appearance.padding.normal * 2
                limit: 4
                enabled: form.ready
                opacity: form.ready ? 1 : Appearance.opacity.disabled
                onPicked: entry => root.add(word.draft, entry)
            }
        }
    }
}
