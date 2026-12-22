pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import "catalogue.js" as Catalogue

Column {
    id: root

    property var rows: []
    property bool joinedAbove: false
    property bool joinedBelow: false

    readonly property var wanted: root.rows.filter(r => Catalogue.present(r, SettingsState) && Catalogue.present(r.group, SettingsState))
    property var shown: []

    onWantedChanged: if (root.wanted.length !== root.shown.length || root.wanted.some((r, i) => r !== root.shown[i]))
        root.shown = root.wanted

    spacing: 2

    property int made: 0

    function cellAt(i: int): SettingsCell {
        return root.made > 0 ? cells.itemAt(i) : null;
    }

    function neighbour(i: int): bool {
        const cell = root.cellAt(i);
        return !!cell && cell.tiled && cell.shown && !cell.trails;
    }

    function itemFor(uid: string): Item {
        const at = root.shown.findIndex(r => r.uid === uid);
        return at < 0 ? null : cells.itemAt(at);
    }

    Repeater {
        id: cells

        model: root.shown
        onItemAdded: root.made += 1
        onItemRemoved: root.made += 1

        delegate: SettingsCell {
            id: cell

            required property var modelData
            required property int index

            width: root.width
            row: cell.modelData
            first: cell.index === 0
            last: cell.index === root.shown.length - 1
            joinedAbove: cell.index === 0 ? root.joinedAbove : root.neighbour(cell.index - 1)
            joinedBelow: cell.index === root.shown.length - 1 ? root.joinedBelow : root.neighbour(cell.index + 1)
            looseAbove: cell.index > 0 && (root.cellAt(cell.index - 1)?.loose ?? false)
            looseBelow: root.cellAt(cell.index + 1)?.loose ?? false
        }
    }
}
