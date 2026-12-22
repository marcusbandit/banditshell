pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../catalogue.js" as Catalogue

Column {
    id: root

    property var row: ({})

    property bool editing: false

    readonly property var shades: [["dim", "Soft"], ["mid", "Normal"], ["bright", "Strong"], ["alarm", "Alarm"]]

    width: parent ? parent.width : 0
    spacing: 2

    Connections {
        target: ThemeEditor

        function onSaved(name: string): void {
            root.editing = false;
            SettingsView.drop(`${name} saved`, "palette", null);
        }
    }

    function close(): void {
        root.editing = false;
        ThemeEditor.cancel();
    }

    component Editor: PagePane {
        id: form

        readonly property real inner: form.width - form.pad * 2
        readonly property bool wide: form.inner >= 480
        property var colours: ThemeEditor.current

        readonly property string problem: ThemeEditor.problem(nameField.draft, form.colours)

        function setShade(key: string, value: string): void {
            if (form.colours[key] === value)
                return;
            const next = Object.assign({}, form.colours);
            next[key] = value;
            form.colours = next;
        }

        onColoursChanged: ThemeEditor.preview(form.colours)

        joinedTop: true

        Column {
            width: form.inner
            spacing: Appearance.padding.normal

            SettingsField {
                id: nameField

                Accessible.name: "Theme name"

                width: form.inner
                height: SettingsLook.control
                placeholder: "Name"
            }

            Repeater {
                model: root.shades

                delegate: Item {
                    id: shade

                    required property var modelData

                    readonly property string key: shade.modelData[0]
                    readonly property string typed: field.draft.trim()

                    width: form.inner
                    height: form.wide ? SettingsLook.control : SettingsLook.control * 2

                    StyledText {
                        id: named

                        Accessible.ignored: true
                        width: 96
                        height: SettingsLook.control
                        verticalAlignment: Text.AlignVCenter
                        text: shade.modelData[1]
                        elide: Text.ElideRight
                    }

                    HueTrack {
                        Accessible.name: `${shade.modelData[1]} colour`
                        x: form.wide ? named.width : 0
                        y: form.wide ? 0 : SettingsLook.control
                        width: form.wide ? field.x - x - Appearance.padding.large : form.inner
                        height: SettingsLook.control
                        colour: /^#[0-9a-fA-F]{6}$/.test(shade.typed) ? shade.typed : ThemeEditor.current[shade.key]
                        onMoved: colour => {
                            field.shown = colour;
                            form.setShade(shade.key, colour);
                        }
                    }

                    SettingsField {
                        id: field

                        property string shown: ThemeEditor.current[shade.key].toUpperCase()

                        Accessible.name: shade.modelData[1]
                        anchors.right: parent.right
                        width: 130
                        height: SettingsLook.control
                        text: field.shown
                        mono: true
                        alarm: !/^#[0-9a-fA-F]{6}$/.test(shade.typed)
                        onCommitted: text => field.shown = text.trim()
                        onDraftChanged: form.setShade(shade.key, field.draft.trim())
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
                    text: Catalogue.sentence(ThemeEditor.failure || (nameField.draft !== "" ? form.problem : ""))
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
                        onClicked: root.close()
                    }

                    SettingsButton {
                        text: ThemeEditor.saving ? "Saving" : "Save"
                        style: "accent"
                        interactive: form.problem === "" && !ThemeEditor.saving
                        onClicked: ThemeEditor.save(nameField.draft, form.colours)
                    }
                }
            }
        }

        Component.onDestruction: if (!ThemeEditor.saving)
            ThemeEditor.cancel()
    }

    SettingsRowFrame {
        width: root.width
        card: true
        joinedBelow: root.editing
        icon: "palette"
        label: "Make your own theme"
        selected: root.editing
        onActivated: root.editing ? root.close() : root.editing = true
    }

    Loader {
        active: root.editing
        visible: active
        width: root.width

        sourceComponent: Editor {}
    }
}
