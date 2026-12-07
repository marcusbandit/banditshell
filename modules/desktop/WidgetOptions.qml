pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "placement.js" as Placement
import "../../services/widget-options.js" as Options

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

    readonly property var optionRows: root.widget?.options ?? []
    readonly property bool hasStates: rows.count > 0
    readonly property bool hasOptions: root.optionRows.length > 0
    readonly property real indent: root.hasStates ? root.dot + Appearance.padding.normal : 0
    readonly property real lineHeight: Math.max(Appearance.font.line.small, Appearance.sizes.toggleHeight) + Appearance.padding.small * 2
    readonly property real span: {
        let w = Math.max(background.natural, WidgetEditor.available ? editRow.natural : 0);
        for (let i = 0; i < rows.count; i++) {
            const row = rows.itemAt(i);
            if (row)
                w = Math.max(w, row.width);
        }
        for (let i = 0; i < options.count; i++) {
            const option = options.itemAt(i);
            if (option)
                w = Math.max(w, option.natural);
        }
        return w;
    }

    signal restPicked(string situation, string size)
    signal editAsked(string mode, var grab)

    function cells(length: real, pitch: real): int {
        return Math.max(1, Math.round((length + root.grid.gap) / pitch));
    }

    function valueOf(key: string): var {
        return root.widget?.chosen?.[key];
    }

    function choose(key: string, value: var): void {
        if (root.widget)
            root.widget.setOption(key, value);
    }

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight

    TextMetrics {
        id: dims

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        text: "00 × 00"
    }

    FontMetrics {
        id: ink

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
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
            visible: root.hasStates && root.hasOptions
            width: root.span
        }

        Repeater {
            id: options

            model: root.optionRows

            OptionRow {}
        }

        Separator {
            visible: root.hasStates || root.hasOptions
            width: root.span
        }

        Item {
            id: background

            readonly property real natural: root.indent + backgroundLabel.implicitWidth + Appearance.padding.large + toggle.implicitWidth

            width: root.span
            height: Math.max(backgroundLabel.implicitHeight, toggle.implicitHeight) + Appearance.padding.small * 2

            StyledText {
                id: backgroundLabel

                anchors.verticalCenter: parent.verticalCenter
                x: root.indent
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

        Separator {
            visible: WidgetEditor.available
            width: root.span
        }

        Item {
            id: editRow

            readonly property real natural: editButton.implicitWidth + Appearance.button.seam + optionsEditButton.width

            visible: WidgetEditor.available
            width: root.span
            height: visible ? editButton.height : 0

            Button {
                id: editButton

                width: parent.width - optionsEditButton.width - Appearance.button.seam
                icon: "auto_awesome"
                text: "Edit widget"
                style: "plate"
                size: 0
                radiusRight: Appearance.button.seamRadius
                onClicked: root.editAsked("widget", null)
            }

            Item {
                id: optionsEditButton

                readonly property real iconSize: Math.round(Appearance.button.iconSize(0) * 0.85)
                readonly property color bg: {
                    const base = Appearance.colour.fillStrong;
                    const layer = optionsEditArea.pressed ? Appearance.colour.fillStrong : optionsEditArea.containsMouse ? Appearance.colour.fill : null;
                    return layer ? Appearance.blend(base, Appearance.colour.text, layer.a) : base;
                }

                anchors.right: parent.right
                width: Math.max(editButton.height, optionsIcons.implicitWidth + Appearance.padding.normal * 2)
                height: editButton.height

                SquircleRect {
                    anchors.fill: parent
                    pill: "object"
                    topLeftRadius: Appearance.button.seamRadius
                    bottomLeftRadius: Appearance.button.seamRadius
                    topRightRadius: parent.height / 2
                    bottomRightRadius: parent.height / 2
                    color: optTone.value
                }

                scale: optPress.value

                Follow {
                    id: optPress

                    target: optionsEditArea.pressed ? Appearance.press.plate : 1
                    speed: Appearance.animation.revealSpeed
                    epsilon: Appearance.animation.fadeEpsilon
                    startsAtTarget: true
                }

                FollowColour {
                    id: optTone

                    target: optionsEditButton.bg
                    speed: Appearance.animation.revealSpeed
                }

                Row {
                    id: optionsIcons

                    anchors.centerIn: parent
                    spacing: 2

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "auto_awesome"
                        size: optionsEditButton.iconSize
                        color: Appearance.colour.text
                    }

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "build"
                        size: Math.round(optionsEditButton.iconSize * 0.9)
                        color: Appearance.colour.text
                    }
                }

                MouseArea {
                    id: optionsEditArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const ok = root.grabToImage(result => root.editAsked("options", result));
                        if (!ok)
                            root.editAsked("options", null);
                    }
                }

                FloatingTooltip {
                    text: "Edit widget settings"
                    shown: optionsEditArea.containsMouse
                }
            }
        }
    }

    component OptionRow: Item {
        id: option

        required property var modelData

        readonly property string kind: option.modelData.kind ?? ""
        readonly property var columns: option.modelData.columns ?? []
        readonly property var lines: option.modelData.rows ?? []
        readonly property real column: {
            let w = Appearance.sizes.toggleWidth;
            for (const c of option.columns)
                w = Math.max(w, Math.ceil(ink.advanceWidth(c.label)));
            return w + Appearance.padding.normal;
        }
        readonly property real lineLabel: {
            let w = 0;
            for (const l of option.lines)
                w = Math.max(w, Math.ceil(ink.advanceWidth(l.label)));
            return w;
        }
        readonly property real natural: option.kind === "toggle" ? root.indent + optionLabel.implicitWidth + Appearance.padding.large + optionToggle.implicitWidth : option.kind === "choice" ? root.indent + optionLabel.implicitWidth + Appearance.padding.large + optionChoice.implicitWidth : option.kind === "grid" ? root.indent + option.lineLabel + Appearance.padding.large + option.columns.length * option.column : 0

        function columnX(index: int): real {
            return option.width - (option.columns.length - index) * option.column;
        }

        width: root.span
        height: option.kind === "separator" ? 1 : option.kind === "grid" ? table.implicitHeight : option.kind === "choice" ? Math.max(root.lineHeight, optionChoice.height) : option.kind === "" ? 0 : root.lineHeight

        Separator {
            visible: option.kind === "separator"
            width: parent.width
        }

        StyledText {
            id: optionLabel

            visible: option.kind === "toggle" || option.kind === "choice"
            x: root.indent
            anchors.verticalCenter: parent.verticalCenter
            text: option.modelData.label ?? ""
            color: Appearance.colour.textDim
        }

        Toggle {
            id: optionToggle

            visible: option.kind === "toggle"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: option.kind === "toggle" && root.valueOf(option.modelData.key) === true
            onToggled: root.choose(option.modelData.key, !optionToggle.checked)
        }

        Segments {
            id: optionChoice

            readonly property var choices: option.modelData.choices ?? []

            visible: option.kind === "choice"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            fit: true
            options: optionChoice.choices.map(c => c.label)
            current: optionChoice.choices.findIndex(c => c.value === root.valueOf(option.modelData.key))
            onPicked: index => root.choose(option.modelData.key, optionChoice.choices[index].value)
        }

        Column {
            id: table

            visible: option.kind === "grid"
            width: parent.width
            spacing: Appearance.padding.small

            Item {
                width: parent.width
                height: root.lineHeight

                Repeater {
                    model: option.columns

                    StyledText {
                        required property var modelData
                        required property int index

                        x: option.columnX(index)
                        width: option.column
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.label
                        color: Appearance.colour.textFaint
                    }
                }
            }

            Repeater {
                model: option.lines

                Item {
                    id: line

                    required property var modelData

                    width: table.width
                    height: root.lineHeight

                    StyledText {
                        x: root.indent
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData.label
                        color: Appearance.colour.textDim
                    }

                    Repeater {
                        model: option.columns

                        Item {
                            id: cell

                            required property var modelData
                            required property int index

                            readonly property string key: Options.gridKey(option.modelData.key, cell.modelData.key, line.modelData.key)

                            x: option.columnX(cell.index)
                            width: option.column
                            height: line.height

                            Toggle {
                                id: cellToggle

                                anchors.centerIn: parent
                                checked: root.valueOf(cell.key) === true
                                onToggled: root.choose(cell.key, !cellToggle.checked)
                            }
                        }
                    }
                }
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
