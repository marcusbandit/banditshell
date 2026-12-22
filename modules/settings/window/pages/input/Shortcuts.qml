pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places
import "../../../../../services/hyprland-lua.js" as HyprlandLua
import "shortcuts.js" as Shortcuts

Column {
    id: root

    property string set: "shell"
    property var held: []
    property string picked: ""
    property bool listening: false
    property bool whole: false
    property var wanted: null
    property var row: root.rows[root.set]

    readonly property var rows: ({
            shell: Places.rowFor("w:keys"),
            files: Places.rowFor("w:keys:1")
        })

    readonly property var lists: ({
            shell: SettingsKeys.shell.map(k => ({
                        id: k.id,
                        name: root.spoken(k),
                        combo: k.combo,
                        mode: k.bind.submap ?? ""
                    })),
            files: SettingsKeys.files.map(k => ({
                        id: k.id,
                        name: root.filesNames[k.id] ?? k.name.replace(/[:_-]/g, " "),
                        combo: k.combo,
                        mode: ""
                    }))
        })

    readonly property var filesNames: ({
            terminal: "Open the terminal",
            "focus:grid": "Go to the files",
            "focus:preview": "Go to the preview",
            "focus:terminal": "Go to the terminal",
            preview: "Show the preview",
            hidden: "Show hidden files",
            sidebar: "Show the sidebar",
            settings: "Open settings",
            back: "Go back",
            forward: "Go forward",
            parent: "Go up a folder",
            home: "Go to the home folder"
        })

    readonly property var panels: ({
            launcher: "the launcher",
            clipboard: "the clipboard",
            hotkeys: "the shortcut sheet",
            files: "Files",
            picker: "the screenshot tool",
            media: "the music player"
        })

    readonly property var list: root.lists[root.set]
    readonly property var found: Shortcuts.found(root.list, find.text, root.held)
    readonly property bool narrowed: find.text !== "" || root.held.length > 0
    readonly property int few: 6
    readonly property var shown: root.whole || root.narrowed ? root.found : root.found.slice(0, root.few)
    readonly property var entry: root.list.find(k => k.id === root.picked) ?? null

    function spoken(key: var): string {
        const panel = /^banditshell panel ([a-z-]+) (toggle|open)$/.exec(key.bind.cmd)?.[1];
        if (panel && !key.bind.description)
            return `Open ${root.panels[panel] ?? panel}`;
        const action = HyprlandLua.bindAction(key.bind.expr, HyprConfig.actionRows);
        const said = key.bind.description || (action ? HyprlandLua.actionDescription(action, HyprConfig.actionRows) : "") || key.bind.action || key.bind.expr;
        const plain = String(said).replace(/\s*\((optional )?arguments?:.*\)$/, "");
        return plain.charAt(0).toUpperCase() + plain.slice(1);
    }

    function show(which: string): void {
        root.set = which;
        root.letGo();
    }

    function pick(id: string): void {
        const again = root.picked === id;
        root.letGo();
        if (!again)
            root.picked = id;
    }

    function letGo(): void {
        root.picked = "";
        root.listening = false;
        root.wanted = null;
    }

    function listen(): void {
        if (root.set === "shell" && !SettingsState.edits())
            return;
        root.wanted = null;
        root.listening = true;
        listener.forceActiveFocus();
    }

    function heard(keys: string): void {
        root.listening = false;
        const combo = root.set === "files" ? Shortcuts.forFiles(keys) : keys;
        if (!root.entry || !combo || Shortcuts.chordOf(combo) === Shortcuts.chordOf(root.entry.combo))
            return;
        const other = Shortcuts.clash(root.list, root.entry, combo);
        if (other)
            root.wanted = {
                combo,
                other
            };
        else
            root.give(combo, null);
    }

    function give(combo: string, other: var): void {
        const which = root.set;
        const mine = root.entry;
        const was = mine.combo;
        const keys = Config.values.files.keys;
        if (other && was && which === "files" && !/\b(ctrl|alt)\b/.test(was))
            return SettingsView.drop("files keys need ctrl or alt", "warning");
        const said = SettingsKeys.rebind(`${which}:${mine.id}`, combo);
        if (!other && said)
            return SettingsView.drop(said, "warning");
        if (other && was)
            SettingsKeys.rebind(`${which}:${other.id}`, was);
        root.letGo();
        SettingsView.drop(`${mine.name}: ${SettingsKeys.hint(combo)}`, "keyboard", which === "shell" && !was ? undefined : {
            label: "Undo",
            run: () => {
                if (which === "files")
                    return Config.set("files.keys", keys);
                SettingsKeys.rebind(`${which}:${mine.id}`, was);
                if (other)
                    SettingsKeys.rebind(`${which}:${other.id}`, combo);
            }
        });
    }

    spacing: 2

    Connections {
        target: SettingsView

        function onFlashChanged(): void {
            const uid = SettingsView.flash?.uid ?? "";
            for (const which of ["shell", "files"])
                if (uid === root.rows[which].uid)
                    root.show(which);
        }
    }

    ShortcutInhibitor {
        window: root.QsWindow.window
        enabled: root.listening
    }

    KeyCatcher {
        id: listener

        focus: root.listening
        onCaught: combo => root.heard(combo)
        onActiveFocusChanged: if (!listener.activeFocus)
            root.listening = false
    }

    PagePane {
        joinedBottom: true

        Item {
            id: bar

            readonly property bool stacked: width < 440

            width: parent.width
            height: bar.stacked ? SettingsLook.control * 2 + SettingsLook.gap : SettingsLook.control

            SearchField {
                id: find

                width: bar.stacked ? bar.width : bar.width - which.width - SettingsLook.gap
                height: SettingsLook.control
                placeholder: "Find a shortcut"
                onTextChanged: root.letGo()
            }

            SettingsSegments {
                id: which

                x: bar.stacked ? 0 : bar.width - width
                y: bar.stacked ? SettingsLook.control + SettingsLook.gap : 0
                width: bar.stacked ? bar.width : 220
                options: ["Desktop", "Files"]
                current: root.set === "shell" ? 0 : 1
                onPicked: index => root.show(index === 0 ? "shell" : "files")
            }
        }

        ShortcutBoard {
            y: bar.height + SettingsLook.pad
            width: parent.width
            used: Shortcuts.table(root.found.map(k => k.combo))
            lit: root.wanted ? Shortcuts.table([root.wanted.combo]) : root.entry ? Shortcuts.table([root.entry.combo]) : Shortcuts.named(root.held)
            onStruck: name => {
                if (root.picked)
                    root.letGo();
                root.held = Shortcuts.toggled(root.held, name);
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.shown.length === 0
        card: true
        joinedAbove: true
        interactive: false
        label: root.list.length === 0 ? "No shortcuts yet" : "Nothing uses these keys"

        SettingsButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.narrowed
            text: "Show all"
            onClicked: {
                find.text = "";
                root.held = [];
            }
        }
    }

    Repeater {
        id: lines

        model: root.shown

        delegate: SettingsRowFrame {
            id: line

            required property var modelData
            required property int index

            readonly property bool mine: root.picked === line.modelData.id
            readonly property var rival: Shortcuts.clash(root.list, line.modelData, line.modelData.combo)

            width: root.width
            card: true
            minHeight: 52
            joinedAbove: true
            joinedBelow: line.index < lines.count - 1 || more.visible
            looseAbove: line.index > 0 && (lines.itemAt(line.index - 1)?.loose ?? false)
            looseBelow: line.index < lines.count - 1 && (lines.itemAt(line.index + 1)?.loose ?? false)
            label: line.modelData.name
            detail: line.rival ? `Same keys as ${line.rival.name}` : ""
            detailColour: Appearance.colour.warning
            selected: line.mine
            below: line.mine && root.wanted ? clash : null
            onActivated: root.pick(line.modelData.id)

            KeyCaps {
                anchors.verticalCenter: parent.verticalCenter
                combo: line.mine && root.wanted ? root.wanted.combo : line.modelData.combo
                listening: line.mine && root.listening
            }

            SettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: line.mine && !root.wanted
                style: root.listening ? "plate" : "accent"
                text: root.listening ? "Cancel" : "Change"
                onClicked: root.listening ? root.letGo() : root.listen()
            }

            Component {
                id: clash

                Item {
                    implicitHeight: SettingsLook.control

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - answers.width - SettingsLook.gap
                        text: root.wanted ? `Taken by ${root.wanted.other.name}` : ""
                        elide: Text.ElideRight
                        color: Appearance.colour.warning
                    }

                    Row {
                        id: answers

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: SettingsLook.gap

                        SettingsButton {
                            text: "Cancel"
                            onClicked: root.letGo()
                        }

                        SettingsButton {
                            style: "accent"
                            text: "Swap"
                            onClicked: root.give(root.wanted.combo, root.wanted.other)
                        }
                    }
                }
            }
        }
    }

    SettingsRowFrame {
        id: more

        width: root.width
        visible: !root.narrowed && root.found.length > root.few
        card: true
        minHeight: 52
        joinedAbove: true
        label: root.whole ? "Show fewer" : `Show all ${root.found.length}`
        onActivated: root.whole = !root.whole

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "expand_more"
            rotation: root.whole ? 180 : 0
            color: Appearance.colour.textDim
        }
    }
}
