pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window.pages.launcher

Column {
    id: root

    property var row: ({})

    property string editing: ""

    readonly property var list: Snippets.list
    readonly property var blank: ({
            id: "",
            name: "",
            keyword: "",
            text: ""
        })

    readonly property var placeholders: ["date", "time", "clipboard", "cursor"]

    width: parent ? parent.width : 0
    spacing: SettingsLook.gap

    function drop(snippet: var): void {
        const at = root.list.findIndex(s => s?.id === snippet.id);
        Snippets.remove(snippet.id);
        if (root.editing === snippet.id)
            root.editing = "";
        SettingsView.drop(`${snippet.name || "snippet"} removed`, "short_text", {
            label: "Undo",
            run: () => Snippets.restore(snippet, at)
        });
    }

    component Editor: EditorPane {
        id: form

        property var snippet: root.blank

        readonly property var clash: Snippets.keywordHolder(keyword.draft, form.snippet.id)
        readonly property bool ready: nameField.draft.trim() !== "" && body.text !== "" && !form.clash

        function save(): void {
            if (!form.ready)
                return;
            Snippets.save({
                id: form.snippet.id,
                name: nameField.draft,
                keyword: keyword.draft,
                text: body.text
            });
            SettingsView.drop(`${nameField.draft.trim()} saved`, "short_text", null);
            root.editing = "";
        }

        Row {
            spacing: Appearance.padding.small

            SettingsField {
                id: nameField

                Accessible.name: "Name"

                width: (form.inner - Appearance.padding.small) * 0.6
                text: form.snippet.name
                placeholder: "Name"
            }

            SettingsField {
                id: keyword

                Accessible.name: "Keyword"

                width: (form.inner - Appearance.padding.small) * 0.4
                text: form.snippet.keyword
                placeholder: "Keyword"
                mono: true
            }
        }

        Item {
            id: box

            width: form.inner
            height: Math.max(Appearance.sizes.rowHeight * 2, body.contentHeight + Appearance.padding.normal * 2)

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.small
                color: Appearance.colour.fillStrong
                stroke: body.activeFocus ? Appearance.colour.textDim : "transparent"
                strokeWidth: body.activeFocus ? Appearance.stroke.ring : 0
            }

            TextEdit {
                id: body

                Accessible.role: Accessible.EditableText
                Accessible.name: "Text to type"
                Accessible.multiLine: true

                anchors.fill: parent
                anchors.margins: Appearance.padding.normal
                text: form.snippet.text
                wrapMode: TextEdit.Wrap
                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.size.small
                renderType: Text.NativeRendering
                color: Appearance.colour.text
                selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
                selectedTextColor: Appearance.colour.text
                selectByMouse: true

                onActiveFocusChanged: {
                    if (activeFocus)
                        Prompts.request(box);
                    else
                        Prompts.release(box);
                }

                Keys.onEscapePressed: event => {
                    body.focus = false;
                    event.accepted = true;
                }

                StyledText {
                    Accessible.ignored: true
                    visible: !body.text
                    text: "Text to type"
                    color: Appearance.colour.textFaint
                }
            }

            Component.onDestruction: Prompts.release(box)
        }

        Flow {
            width: form.inner
            spacing: Appearance.padding.small

            Repeater {
                model: root.placeholders

                delegate: SettingsButton {
                    required property string modelData

                    text: modelData
                    style: "plate"
                    onClicked: {
                        body.insert(body.cursorPosition, `{${modelData}}`);
                        body.forceActiveFocus();
                    }
                }
            }
        }

        Item {
            width: form.inner
            height: actions.height

            StyledText {
                anchors.left: parent.left
                anchors.right: actions.left
                anchors.rightMargin: Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter
                visible: !!form.clash
                text: form.clash ? `${keyword.draft.trim()} is ${form.clash.name}'s keyword` : ""
                color: Appearance.colour.alarm
                elide: Text.ElideRight
            }

            Row {
                id: actions

                anchors.right: parent.right
                spacing: Appearance.padding.small

                SettingsButton {
                    text: "Cancel"
                    style: "bare"
                    onClicked: root.editing = ""
                }

                SettingsButton {
                    text: "Save"
                    style: "accent"
                    interactive: form.ready
                    onClicked: form.save()
                }
            }
        }
    }

    Shelf {
        id: shelf

        Repeater {
            model: ScriptModel {
                values: root.list.filter(s => !!s?.id)
                objectProp: "id"
            }

            delegate: ShelfTile {
                id: tile

                required property var modelData

                readonly property string preview: Snippets.preview(tile.modelData)

                width: shelf.cell
                lines: 3
                keyword: tile.modelData.keyword ?? ""
                title: tile.modelData.name || tile.preview
                body: tile.modelData.text ?? ""
                selected: root.editing === tile.modelData.id
                onPressed: root.editing = tile.selected ? "" : tile.modelData.id
                onRemoved: root.drop(tile.modelData)
            }
        }

        ShelfTile {
            width: shelf.cell
            lines: root.list.length ? 3 : 1
            adder: true
            title: "Add a snippet"
            selected: root.editing === "new"
            onPressed: root.editing = selected ? "" : "new"
        }
    }

    Repeater {
        model: root.editing === "" ? [] : [root.editing]

        delegate: Editor {
            id: open

            required property string modelData

            width: root.width
            snippet: root.list.find(s => s?.id === open.modelData) ?? root.blank
        }
    }
}
