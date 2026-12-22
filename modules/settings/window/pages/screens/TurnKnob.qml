pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Knob {
    id: root

    Row {
        spacing: 6

        Repeater {
            model: root.choices

            delegate: SquircleRect {
                id: way

                required property var modelData
                required property int index

                readonly property bool on: way.index === root.current
                readonly property bool upright: way.modelData[0] % 180 !== 0
                readonly property color ink: way.on ? Appearance.colour.onChosen : Appearance.colour.text

                Accessible.role: Accessible.RadioButton
                Accessible.name: `Rotation ${way.modelData[1]}`
                Accessible.checkable: true
                Accessible.checked: way.on
                Accessible.onPressAction: root.pick(way.index)
                Accessible.onToggleAction: root.pick(way.index)

                width: (root.width - 18) / 4
                height: 52
                radius: Appearance.rounding.normal
                color: way.on ? Appearance.colour.chosen : pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                rim: way.on ? 0 : 1

                Item {
                    anchors.centerIn: parent
                    width: 32
                    height: 20
                    rotation: way.modelData[0]

                    SquircleRect {
                        anchors.fill: parent
                        radius: 3
                        color: "transparent"
                        stroke: way.ink
                        strokeWidth: 2
                    }

                    SquircleRect {
                        x: 6
                        y: 5
                        width: 20
                        height: 3
                        color: way.ink
                    }
                }

                MouseArea {
                    id: pointer

                    Accessible.ignored: true
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(way.index)
                }
            }
        }
    }
}
