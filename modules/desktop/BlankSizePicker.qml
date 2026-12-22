pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property Item widget

    readonly property int cols: root.widget?.blankCols ?? 16
    readonly property int rows: root.widget?.blankRows ?? 3
    readonly property var presets: [
        { cols: 16, rows: 3 },
        { cols: 16, rows: 6 },
        { cols: 16, rows: 12 },
        { cols: 8, rows: 6 },
        { cols: 22, rows: 8 }
    ]

    function resizeTo(c: int, r: int): void {
        if (!root.widget)
            return;
        DesktopLayout.resizeBlank(root.widget.key, c, r);
    }

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight

    Column {
        id: body

        spacing: Appearance.padding.normal

        StepperRow {
            label: "Width"
            value: root.cols
            min: 2
            max: 48
            onStepped: v => root.resizeTo(v, root.rows)
        }

        StepperRow {
            label: "Height"
            value: root.rows
            min: 1
            max: 32
            onStepped: v => root.resizeTo(root.cols, v)
        }

        Separator {
            width: body.width
        }

        Flow {
            id: presetFlow

            width: Math.max(Math.round(Appearance.font.size.small * 20), 200)
            spacing: Appearance.padding.small

            Repeater {
                model: root.presets

                delegate: Button {
                    id: chip

                    required property var modelData

                    text: `${chip.modelData.cols} × ${chip.modelData.rows}`
                    style: "plate"
                    size: 0
                    checkable: true
                    checked: root.cols === chip.modelData.cols && root.rows === chip.modelData.rows
                    onToggled: root.resizeTo(chip.modelData.cols, chip.modelData.rows)
                }
            }
        }
    }

    component StepperRow: Item {
        id: row

        required property string label
        required property int value
        required property int min
        required property int max

        signal stepped(int next)

        width: presetFlow.width
        height: Math.max(labelText.implicitHeight, controls.implicitHeight)

        StyledText {
            id: labelText

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
            Accessible.ignored: true
            color: Appearance.colour.textDim
        }

        Row {
            id: controls

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.small

            Button {
                icon: "remove"
                Accessible.name: `Decrease ${row.label.toLowerCase()}`
                style: "plate"
                size: 0
                interactive: row.value > row.min
                onClicked: row.stepped(Math.max(row.min, row.value - 1))
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(Appearance.font.size.small * 3)
                horizontalAlignment: Text.AlignHCenter
                text: `${row.value}`
                Accessible.name: `${row.label} ${row.value}`
                color: Appearance.colour.text
                font.weight: Font.DemiBold
            }

            Button {
                icon: "add"
                Accessible.name: `Increase ${row.label.toLowerCase()}`
                style: "plate"
                size: 0
                interactive: row.value < row.max
                onClicked: row.stepped(Math.min(row.max, row.value + 1))
            }
        }

        WheelHandler {
            onWheel: event => {
                const delta = event.angleDelta.y > 0 ? 1 : -1;
                const next = Math.max(row.min, Math.min(row.max, row.value + delta));
                if (next !== row.value)
                    row.stepped(next);
            }
        }
    }
}
