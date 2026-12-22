pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.quick
import "../../places.js" as Places

PageGroup {
    id: root

    property var place: null

    readonly property bool arc: SettingsState.v("arcEdge")
    readonly property bool beside: root.width >= 700
    readonly property var panelRows: ["quickSliders", "quickEdge", "quickEdgeLength", "quickLinger"]
    readonly property var arcRows: ["arcSize", "arcSounds", "quickEdgeLength"]

    component Elsewhere: Repeater {

        delegate: Item {
            required property string modelData

            property var row: Places.rowFor(modelData)

            anchors.fill: parent
        }
    }

    function open(arc: bool): void {
        SettingsState.set("arcEdge", arc);
    }

    function ask(card: Item, x: real, y: real): void {
        if (SettingsState.offersReset("arcEdge"))
            SettingsView.askMenuAt(card, x, y, [{
                    icon: "restart_alt",
                    label: "Reset to default",
                    run: () => SettingsState.reset("arcEdge")
                }], -1);
    }

    Item {
        width: root.width
        height: forms.y + forms.height > pane.height ? forms.y + forms.height : pane.height

        PagePane {
            id: pane

            width: root.beside ? root.width - Math.min(230, root.width * 0.32) - Appearance.padding.small : root.width
            height: Math.max(implicitHeight, root.beside ? 312 : 0)

            PanelBoard {
                id: board

                width: parent.width
            }
        }

        Item {
            id: forms

            readonly property real each: root.beside ? (pane.height - Appearance.padding.small) / 2 : (root.width - Appearance.padding.small) / 2

            x: root.beside ? pane.width + Appearance.padding.small : 0
            y: root.beside ? 0 : pane.height + Appearance.padding.small
            width: root.width - x
            height: root.beside ? pane.height : 160

            OpensCard {
                id: panelCard

                width: root.beside ? parent.width : forms.each
                height: root.beside ? forms.each : parent.height
                label: "Panel"
                chosen: !root.arc
                onPicked: root.open(false)
                onAsked: (x, y) => root.ask(panelCard, x, y)

                Elsewhere {
                    model: root.arc ? root.panelRows.filter(key => !root.arcRows.includes(key)) : []
                }
            }

            OpensCard {
                id: arcCard

                x: root.beside ? 0 : forms.each + Appearance.padding.small
                y: root.beside ? forms.each + Appearance.padding.small : 0
                width: panelCard.width
                height: panelCard.height
                row: Places.rowFor("arcEdge")
                arc: true
                label: "Arc"
                chosen: root.arc
                onPicked: root.open(true)
                onAsked: (x, y) => root.ask(arcCard, x, y)

                Elsewhere {
                    model: root.arc ? [] : root.arcRows.filter(key => !root.panelRows.includes(key))
                }
            }
        }
    }

    Item {
        width: 1
        height: Appearance.padding.small
    }

    PageRows {
        width: root.width
        refs: root.arc ? root.arcRows : root.panelRows
    }
}
