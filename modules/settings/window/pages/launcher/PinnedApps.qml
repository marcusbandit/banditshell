pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property var row: Places.rowFor("w:chips:0")
    readonly property var apps: Apps.starredApps
    readonly property int columns: Math.max(4, Math.floor((root.width - root.pad * 2 + 8) / 88))
    readonly property real cell: (root.width - root.pad * 2 - (root.columns - 1) * 8) / root.columns
    readonly property bool list: SettingsState.v("concept") === "list"

    property bool adding: false

    function drop(entry: var): void {
        const since = Apps.starred[entry.id];
        Apps.setStarred(entry, false);
        SettingsView.drop(`${entry.name} unpinned`, "keep_off", {
            label: "Undo",
            run: () => Config.set("launcher.starred", Object.assign({}, Apps.starred, {
                    [entry.id]: since
                }))
        });
    }

    function ask(host: Item, entry: var, at: int, x: real, y: real): void {
        const actions = [];
        if (at > 0)
            actions.push({
                icon: "arrow_back",
                label: "Move left",
                run: () => Apps.moveStarred(entry, -1)
            });
        if (at < root.apps.length - 1)
            actions.push({
                icon: "arrow_forward",
                label: "Move right",
                run: () => Apps.moveStarred(entry, 1)
            });
        actions.push({
            icon: "keep_off",
            label: "Unpin",
            apart: actions.length > 0,
            run: () => root.drop(entry)
        });
        SettingsView.askMenuAt(host, x, y, actions, -1);
    }

    component Cell: Item {
        id: cell

        property string name: ""
        readonly property bool keyable: true
        readonly property bool lit: touch.containsMouse
        default property alias face: face.data

        signal asked(real x, real y)

        function press(): void {
            cell.asked(cell.width / 2, cell.height / 2);
        }

        Accessible.role: Accessible.Button
        Accessible.name: cell.name
        Accessible.onPressAction: cell.press()

        width: root.cell
        height: 96

        FocusMark {
            shown: cell.activeFocus
        }

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: cell.lit ? Appearance.colour.fillStrong : Appearance.colour.fill
        }

        MouseArea {
            id: touch

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => cell.asked(mouse.x, mouse.y)
        }

        Item {
            id: face

            width: parent.width
            height: 64
        }

        StyledText {
            Accessible.ignored: true
            x: 4
            y: 64
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            text: cell.name
            elide: Text.ElideRight
            color: cell.lit ? Appearance.colour.text : Appearance.colour.textDim
        }
    }

    Column {
        width: parent.width
        spacing: Appearance.padding.small

        Grid {
            columns: root.columns
            spacing: 8

            Repeater {
                model: root.apps

                delegate: Cell {
                    id: pinned

                    required property var modelData
                    required property int index

                    name: pinned.modelData.name ?? ""
                    onAsked: (x, y) => root.ask(pinned, pinned.modelData, pinned.index, x, y)

                    AppMark {
                        anchors.centerIn: parent
                        spec: AppIcons.markFor(pinned.modelData.id, "colour")
                        size: 40
                    }
                }
            }

            Cell {
                name: root.list ? "Pin" : "Add"
                onAsked: {
                    root.adding = !root.adding;
                    if (root.adding)
                        Qt.callLater(picker.take);
                }

                Icon {
                    anchors.centerIn: parent
                    name: "add"
                    size: 32
                    color: Appearance.colour.textDim
                }
            }
        }

        MenuLayer {
            width: parent.width
            open: root.adding

            AppPicker {
                id: picker

                exclude: root.apps.map(e => e.id)
                onPicked: entry => {
                    Apps.setStarred(entry, true);
                    root.adding = false;
                }
            }
        }
    }
}
