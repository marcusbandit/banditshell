pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.controls
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window
import qs.modules.workshop
import qs.services
import "../catalogue.js" as Catalogue

Column {
    id: root

    property var row: ({})

    readonly property string picked: SettingsState.v("layout")
    readonly property string refusal: SettingsState.hyprRefusal("layout")
    readonly property string refusalWhere: /\(([^)]*)\)/.exec(root.refusal)?.[1] ?? ""

    property bool customOpen: false
    readonly property int columns: {
        const fit = Math.max(1, Math.floor((root.width + Appearance.padding.small) / (132 + Appearance.padding.small)));
        return fit >= 5 ? 5 : Math.min(3, fit);
    }
    readonly property real cell: (root.width - (root.columns - 1) * Appearance.padding.small) / root.columns

    width: parent ? parent.width : 0

    HoverHandler {
        onHoveredChanged: if (!hovered)
            SettingsView.layoutHover = ""
    }

    Grid {
        columns: root.columns
        spacing: Appearance.padding.small

        Repeater {
            model: Catalogue.LAYOUTS

            delegate: PickCard {
                id: card

                required property var modelData

                readonly property bool ready: SettingsState.layoutAvailable(card.modelData.id)

                width: root.cell
                drawn: Math.round((width - inset * 2) * 10 / 16)
                label: Catalogue.sentence(card.modelData.name)
                available: card.ready
                on: root.picked === card.modelData.id

                onHoveredChanged: if (card.hovered)
                    SettingsView.layoutHover = card.modelData.id

                onPicked: {
                    const id = card.modelData.id;
                    if (id === "custom") {
                        root.customOpen = !root.customOpen;
                        return;
                    }
                    root.customOpen = false;
                    if (card.ready)
                        SettingsState.set("layout", id);
                    else
                        SettingsView.drop(`${card.modelData.name} is not loaded · ${SettingsState.layoutHowTo(id)}`, "extension");
                }

                MiniDesk {
                    anchors.fill: parent
                    layout: card.modelData.id
                    seen: card.hovered
                    passes: 1
                }
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.refusal !== ""
        card: true
        interactive: false
        icon: "edit_off"
        label: "Your config sets this"
        detail: root.refusalWhere ? `${root.refusalWhere} · edit it there` : root.refusal
    }

    MenuLayer {
        width: root.width
        open: root.picked === "custom" || root.customOpen || LayoutDraft.editing

        SettingsRowFrame {
            width: parent.width
            interactive: false
            icon: "extension"
            label: "Custom layout"
            detail: SettingsState.customInUse || (WorkshopLayouts.layouts.length ? WorkshopLayouts.layouts.map(m => m.name).join(" · ") : "nothing drawn yet")

            SettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "draw"
                text: "Draw one"
                visible: !LayoutDraft.editing || LayoutDraft.original !== ""
                onClicked: LayoutDraft.open("", "stage")
            }
        }

        Repeater {
            model: WorkshopLayouts.layouts

            delegate: SettingsRowFrame {
                id: saved

                required property var modelData

                readonly property string layoutName: `lua:${saved.modelData.name}`
                readonly property bool inUse: WindowLayouts.current === saved.layoutName

                width: parent.width
                interactive: false
                icon: "dashboard"
                label: saved.modelData.name
                detail: saved.inUse ? "in use" : WorkshopLayouts.isReady(saved.modelData.name) ? "loaded" : WorkshopLayouts.possible ? "not loaded" : "needs Hyprland with a Lua config"

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Appearance.padding.small

                    SettingsButton {
                        size: 0
                        icon: "play_arrow"
                        text: "Use"
                        visible: !saved.inUse
                        interactive: WorkshopLayouts.isReady(saved.modelData.name)
                        onClicked: WindowLayouts.use(saved.layoutName)
                    }

                    SettingsButton {
                        size: 0
                        icon: "edit"
                        text: "Edit"
                        onClicked: LayoutDraft.open(saved.modelData.name, "stage")
                    }

                    SettingsTool {
                        icon: "delete"
                        tip: saved.inUse ? `remove it and go back to ${WorkshopLayouts.fallbackLayout.replace(/^lua:/, "")}` : "remove it"
                        onClicked: WorkshopLayouts.remove(saved.modelData.name)
                    }
                }
            }
        }

        Loader {
            width: parent.width
            active: LayoutDraft.editing
            visible: active

            sourceComponent: LayoutWorkshop {
                withPreview: SettingsView.pin?.type !== "workshop"
            }
        }
    }

    function showWorkshop(): void {
        if (LayoutDraft.editing && !SettingsView.compact && SettingsView.pin?.type !== "workshop")
            SettingsView.openPin("workshop", LayoutDraft.model.name, "");
        else if (!LayoutDraft.editing && SettingsView.pin?.type === "workshop")
            SettingsView.unpin();
    }

    function takeDrawing(): void {
        if (SettingsView.drawing === null)
            return;
        LayoutDraft.openLater(SettingsView.drawing);
        SettingsView.drawing = null;
    }

    Component.onCompleted: {
        root.takeDrawing();
        root.showWorkshop();
    }

    Connections {
        target: SettingsView

        function onDrawingChanged(): void {
            root.takeDrawing();
        }
    }

    Connections {
        target: LayoutDraft

        function onEditingChanged(): void {
            root.showWorkshop();
        }
    }
}
