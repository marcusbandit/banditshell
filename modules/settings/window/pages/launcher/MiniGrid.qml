pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property var apps: []
    property string glyph: ""
    property real icon: 63

    readonly property int columns: 6
    readonly property real cell: root.icon + Appearance.padding.large * 2

    implicitHeight: Math.ceil(root.apps.length / root.columns) * root.cell

    Repeater {
        model: root.apps

        delegate: Item {
            id: tile

            required property var modelData
            required property int index

            readonly property int line: Math.floor(tile.index / root.columns)
            readonly property int across: Math.min(root.columns, root.apps.length - tile.line * root.columns)

            x: root.width / 2 + (tile.index % root.columns - tile.across / 2) * root.cell
            y: tile.line * root.cell
            width: root.cell
            height: root.cell

            SquircleRect {
                anchors.fill: parent
                anchors.margins: Appearance.padding.small
                visible: tile.index === 0 && root.glyph === "keep"
                radius: Appearance.rounding.normal
                color: Appearance.colour.fillStronger
            }

            SquircleRect {
                anchors.centerIn: parent
                visible: !tile.modelData
                width: root.icon
                height: root.icon
                radius: root.icon * 0.28
                color: Appearance.colour.fillStronger

                Icon {
                    anchors.centerIn: parent
                    name: root.glyph
                    fill: 1
                    size: root.icon * 0.5
                }
            }

            AppMark {
                anchors.centerIn: parent
                visible: !!tile.modelData
                size: root.icon
                spec: tile.modelData ? AppIcons.markFor(tile.modelData.id, "colour") : ""
            }
        }
    }
}
