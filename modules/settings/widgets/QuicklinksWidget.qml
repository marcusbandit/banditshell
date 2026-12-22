pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window.pages.launcher
import "../../../services/quicklinks.js" as Quicklinks

Column {
    id: root

    property var row: ({})

    property int editing: -1

    readonly property int adding: -2

    readonly property var list: Config.values.launcher.typing.quicklinks ?? []
    readonly property var blank: ({
            name: "",
            keyword: "",
            url: "https://"
        })

    width: parent ? parent.width : 0
    spacing: SettingsLook.gap

    function drop(at: int): void {
        const link = root.list[at];
        Config.set("launcher.typing.quicklinks", root.list.filter((l, i) => i !== at));
        root.editing = -1;
        SettingsView.drop(`${link.name} removed`, "link_off", {
            label: "Undo",
            run: () => {
                const back = root.list.slice();
                back.splice(Math.min(at, back.length), 0, link);
                Config.set("launcher.typing.quicklinks", back);
            }
        });
    }

    component Editor: EditorPane {
        id: form

        property var link: root.blank
        property int at: root.adding

        readonly property var draft: ({
                name: nameField.draft.trim(),
                keyword: Quicklinks.cleanKeyword(keyword.draft),
                url: address.draft.trim()
            })
        readonly property var clash: Quicklinks.keywordHolder(root.list, form.draft.keyword, form.at)
        readonly property string problem: form.clash ? `${form.draft.keyword} is ${form.clash.name}'s keyword` : Quicklinks.problem(form.draft)

        function save(): void {
            if (form.problem)
                return;
            Config.set("launcher.typing.quicklinks", Quicklinks.withLink(root.list, form.draft, form.at));
            SettingsView.drop(`${form.draft.name} saved`, "link", null);
            root.editing = -1;
        }

        Row {
            spacing: Appearance.padding.small

            SettingsField {
                id: nameField

                Accessible.name: "Name"

                width: (form.inner - Appearance.padding.small) * 0.6
                text: form.link.name
                placeholder: "Name"
            }

            SettingsField {
                id: keyword

                Accessible.name: "Keyword"

                width: (form.inner - Appearance.padding.small) * 0.4
                text: form.link.keyword
                placeholder: "Keyword"
                mono: true
            }
        }

        SettingsField {
            id: address

            Accessible.name: "Address"

            width: form.inner
            text: form.link.url
            placeholder: "https://example.com/search?q={query}"
            mono: true
        }

        Item {
            width: form.inner
            height: actions.height

            StyledText {
                anchors.left: parent.left
                anchors.right: actions.left
                anchors.rightMargin: Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter
                text: form.problem || Quicklinks.resolve(form.draft.url, Quicklinks.sample(form.draft.url) || "cats")
                color: form.problem ? Appearance.colour.alarm : Appearance.colour.textFaint
                elide: Text.ElideMiddle
            }

            Row {
                id: actions

                anchors.right: parent.right
                spacing: Appearance.padding.small

                SettingsButton {
                    text: "Cancel"
                    style: "bare"
                    onClicked: root.editing = -1
                }

                SettingsButton {
                    text: "Save"
                    style: "accent"
                    interactive: !form.problem
                    onClicked: form.save()
                }
            }
        }
    }

    Shelf {
        id: shelf

        Repeater {
            model: root.list

            delegate: ShelfTile {
                id: tile

                required property var modelData
                required property int index

                width: shelf.cell
                keyword: Quicklinks.cleanKeyword(tile.modelData.keyword)
                title: tile.modelData.name
                body: Quicklinks.hostOf(tile.modelData.url)
                selected: root.editing === tile.index
                onPressed: root.editing = tile.selected ? -1 : tile.index
                onRemoved: root.drop(tile.index)
            }
        }

        ShelfTile {
            width: shelf.cell
            adder: true
            title: "Add a quicklink"
            selected: root.editing === root.adding
            onPressed: root.editing = selected ? -1 : root.adding
        }
    }

    Repeater {
        model: root.editing === -1 ? [] : [root.editing]

        delegate: Editor {
            id: open

            required property int modelData

            width: root.width
            link: root.list[open.modelData] ?? root.blank
            at: open.modelData
        }
    }
}
