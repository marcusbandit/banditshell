pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "placement.js" as Placement

Item {
    id: root

    required property Item widget
    required property var grid

    readonly property var situations: root.widget?.situations ?? []
    readonly property real dot: Math.round(Appearance.padding.small * 1.5)
    readonly property real cellHeight: Math.round(Appearance.font.iconSize * 3)
    readonly property real cellPad: Appearance.padding.small
    readonly property real squeeze: 0.6
    readonly property real labelWidth: {
        let w = 0;
        for (let i = 0; i < rows.count; i++) {
            const row = rows.itemAt(i);
            if (row)
                w = Math.max(w, row.labelWidth);
        }
        return w;
    }

    signal restPicked(string situation, string size)

    function cells(length: real, pitch: real): int {
        return Math.max(1, Math.round((length + root.grid.gap) / pitch));
    }

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight

    TextMetrics {
        id: dims

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        text: "00 × 00"
    }

    Column {
        id: body

        spacing: Appearance.padding.small

        Repeater {
            id: rows

            model: root.situations

            StateRow {}
        }

        Separator {
            visible: rows.count > 0
            width: body.width
        }

        Item {
            width: Math.max(backgroundLabel.implicitWidth + Appearance.padding.large + toggle.implicitWidth, rows.count > 0 ? body.width : 0)
            height: Math.max(backgroundLabel.implicitHeight, toggle.implicitHeight) + Appearance.padding.small * 2

            StyledText {
                id: backgroundLabel

                anchors.verticalCenter: parent.verticalCenter
                x: rows.count > 0 ? root.dot + Appearance.padding.normal : 0
                text: "Hide background until hover"
                color: Appearance.colour.textDim
            }

            Toggle {
                id: toggle

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.widget?.clearAtRest ?? false
                onToggled: if (root.widget)
                    DesktopLayout.setClear(root.widget.key, !root.widget.clearAtRest)
            }
        }
    }

    component StateRow: Item {
        id: row

        required property var modelData
        required property int index

        readonly property bool current: root.widget?.situation === row.modelData.key
        readonly property var choices: Placement.choicesOf(row.modelData, root.widget?.forms ?? [])
        readonly property string picked: root.widget ? root.widget.restIn(row.modelData.key) : ""
        readonly property var sample: root.widget ? root.widget.sampleIn(row.modelData.key) : null
        readonly property real labelWidth: label.implicitWidth
        readonly property real lead: root.dot + Appearance.padding.normal + root.labelWidth + Appearance.padding.large
        readonly property var spans: {
            const out = {};
            for (let i = 0; i < measures.count; i++) {
                const loader = measures.itemAt(i);
                if (loader && loader.item) {
                    const box = Placement.boxOf(loader.item.implicitWidth, loader.item.implicitHeight, root.grid);
                    out[loader.size] = {
                        cols: root.cells(box.width, root.grid.px),
                        rows: root.cells(box.height, root.grid.py)
                    };
                }
            }
            return out;
        }
        readonly property real tallest: Math.max(1, ...Object.keys(row.spans).map(k => row.spans[k].rows))
        readonly property real unit: (root.cellHeight - root.cellPad * 2) / Math.pow(row.tallest, root.squeeze)

        function tileOf(size: string): size {
            const span = row.spans[size];
            if (!span)
                return Qt.size(dims.width + root.cellPad * 2, root.cellHeight * 0.5);
            const w = Math.round(Math.pow(span.cols, root.squeeze) * row.unit);
            const h = Math.round(Math.pow(span.rows, root.squeeze) * row.unit);
            return Qt.size(Math.max(w, dims.width + root.cellPad * 2), Math.max(h, dims.height + root.cellPad));
        }

        width: row.lead + tiles.implicitWidth
        height: root.cellHeight

        Item {
            visible: false

            Repeater {
                id: measures

                model: root.widget?.forms ?? []

                Loader {
                    id: measure

                    required property string modelData
                    readonly property string size: modelData

                    enabled: false
                    sourceComponent: root.widget ? root.widget.faceOf(modelData) : null

                    Binding {
                        target: measure.item
                        property: "sample"
                        value: row.sample
                        when: !!measure.item && row.sample !== null && measure.item.sample !== undefined
                    }
                }
            }
        }

        SquircleRect {
            anchors.verticalCenter: parent.verticalCenter
            width: root.dot
            height: root.dot
            pill: "object"
            color: Appearance.colour.text
            visible: row.current
        }

        StyledText {
            id: label

            x: root.dot + Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.label
            color: row.current ? Appearance.colour.text : Appearance.colour.textDim
            font.weight: row.current ? Font.DemiBold : Font.Normal
        }

        Row {
            id: tiles

            x: row.lead
            spacing: 0

            Repeater {
                model: row.choices

                Item {
                    id: cell

                    required property string modelData

                    readonly property bool chosen: row.picked === cell.modelData
                    readonly property bool hidden: cell.modelData === "hidden"
                    readonly property size tile: row.tileOf(cell.modelData)
                    readonly property var span: row.spans[cell.modelData]

                    width: (cell.hidden ? root.cellHeight - root.cellPad * 2 : cell.tile.width) + root.cellPad * 2
                    height: root.cellHeight

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small
                        color: Appearance.colour.fill
                        visible: hover.hovered && !cell.chosen
                    }

                    SquircleRect {
                        id: shape

                        visible: !cell.hidden
                        x: root.cellPad
                        y: parent.height - root.cellPad - height
                        width: cell.tile.width
                        height: cell.tile.height
                        radius: Math.min(Appearance.rounding.small, Math.min(width, height) / 3)
                        color: cell.chosen ? Appearance.colour.chosen : Appearance.colour.fillStrong

                        StyledText {
                            anchors.centerIn: parent
                            visible: !!cell.span
                            text: cell.span ? `${cell.span.cols} × ${cell.span.rows}` : ""
                            color: cell.chosen ? Appearance.colour.onChosen : Appearance.colour.textDim
                            font.pixelSize: Appearance.font.size.small
                        }
                    }

                    Icon {
                        visible: cell.hidden
                        anchors.centerIn: parent
                        name: "visibility_off"
                        size: Appearance.icon.small
                        fill: cell.chosen ? 1 : 0
                        color: cell.chosen ? Appearance.colour.text : Appearance.colour.textFaint
                    }

                    SquircleRect {
                        visible: cell.hidden && cell.chosen
                        anchors.fill: parent
                        anchors.margins: root.cellPad
                        radius: Appearance.rounding.small
                        stroke: Appearance.colour.text
                        strokeWidth: 1.5
                    }

                    HoverHandler {
                        id: hover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.restPicked(row.modelData.key, cell.modelData)
                    }
                }
            }
        }
    }
}
