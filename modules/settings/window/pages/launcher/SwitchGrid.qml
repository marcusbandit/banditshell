pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.settings

Item {
    id: root

    property var rows: []
    property var faces: ({})
    property int columns: 2
    property bool plated: false
    property bool joinedBelow: false

    readonly property int count: root.rows.length
    readonly property int lines: Math.ceil(root.count / root.columns)
    readonly property real tall: root.plated ? 92 : 76

    width: parent ? parent.width : 0
    implicitHeight: root.lines * (root.tall + 2) - 2

    Repeater {
        model: root.rows

        delegate: SwitchTile {
            id: tile

            required property var modelData
            required property int index

            readonly property int line: Math.floor(tile.index / root.columns)
            readonly property int across: tile.line === root.lines - 1 ? root.count - tile.line * root.columns : root.columns
            readonly property int spot: tile.index - tile.line * root.columns
            readonly property var face: root.faces[tile.modelData.k] ?? ({})

            row: tile.modelData
            plated: root.plated
            icon: tile.face.icon ?? ""
            title: tile.face.name ?? ""
            sample: tile.face.result ?? ""
            width: (root.width - (tile.across - 1) * 2) / tile.across
            x: tile.spot * (tile.width + 2)
            y: tile.line * (root.tall + 2)
            joinedLeft: tile.spot > 0
            joinedRight: tile.spot < tile.across - 1
            joinedTop: tile.line > 0
            joinedBottom: tile.line < root.lines - 1 || root.joinedBelow
        }
    }
}
