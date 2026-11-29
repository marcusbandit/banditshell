pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "placement.js" as Placement

Item {
    id: root

    required property Item widget

    readonly property var situations: root.widget?.situations ?? []
    readonly property var names: ({
            small: "Small",
            strip: "Strip",
            medium: "Medium",
            large: "Large",
            hidden: "Hidden"
        })
    readonly property real dot: Math.round(Appearance.padding.small * 1.5)
    readonly property real labelWidth: {
        let w = background.labelWidth;
        for (let i = 0; i < rows.count; i++) {
            const row = rows.itemAt(i);
            if (row)
                w = Math.max(w, row.labelWidth);
        }
        return w;
    }
    readonly property real choiceWidth: {
        let w = 0;
        for (let i = 0; i < rows.count; i++) {
            const row = rows.itemAt(i);
            if (row)
                w = Math.max(w, row.choiceWidth);
        }
        return w;
    }

    signal restPicked(string situation, string size)

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight

    Column {
        id: body

        spacing: Appearance.padding.normal

        Repeater {
            id: rows

            model: root.situations

            StateRow {}
        }

        Separator {
            visible: rows.count > 0
            width: background.width
        }

        Item {
            id: background

            readonly property real labelWidth: backgroundLabel.implicitWidth

            width: Math.max(root.dot + Appearance.padding.normal + root.labelWidth + Appearance.padding.large + root.choiceWidth, backgroundLabel.implicitWidth + Appearance.padding.large + toggle.implicitWidth)
            height: Math.max(backgroundLabel.implicitHeight, toggle.implicitHeight)

            StyledText {
                id: backgroundLabel

                anchors.verticalCenter: parent.verticalCenter
                x: rows.count > 0 ? root.dot + Appearance.padding.normal : 0
                text: "Hide background until hover"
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
        readonly property real labelWidth: label.implicitWidth
        readonly property real choiceWidth: choice.implicitWidth

        width: root.dot + Appearance.padding.normal + root.labelWidth + Appearance.padding.large + root.choiceWidth
        height: Math.max(label.implicitHeight, choice.implicitHeight)

        SquircleRect {
            anchors.verticalCenter: parent.verticalCenter
            width: root.dot
            height: root.dot
            pill: "object"
            color: Appearance.colour.accent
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

        Segments {
            id: choice

            x: root.dot + Appearance.padding.normal + root.labelWidth + Appearance.padding.large
            anchors.verticalCenter: parent.verticalCenter
            width: root.choiceWidth
            options: row.choices.map(c => root.names[c] ?? c)
            current: row.choices.indexOf(row.picked)
            onPicked: index => root.restPicked(row.modelData.key, row.choices[index])
        }
    }
}
