import QtQuick
import qs.components
import qs.modules.settings

Item {
    id: root

    property bool windows: false
    property color ink: "transparent"

    readonly property real wide: Math.min(root.width, root.height * 16 / 9)

    SquircleRect {
        anchors.centerIn: parent
        width: root.wide
        height: root.wide * 9 / 16
        radius: 8
        color: Qt.alpha(root.ink, 0.12)
        stroke: Qt.alpha(root.ink, 0.5)
        strokeWidth: 1.5

        SquircleRect {
            x: 9
            y: 9
            width: parent.width * 0.58
            height: parent.height - 18
            visible: root.windows
            radius: 5
            color: Qt.alpha(root.ink, 0.14)
            stroke: Qt.alpha(root.ink, 0.5)
            strokeWidth: 1

            Row {
                x: 6
                y: 6
                spacing: 4

                Repeater {
                    model: 3

                    delegate: SquircleRect {
                        width: 5
                        height: 5
                        pill: "object"
                        color: Qt.alpha(root.ink, 0.6)
                    }
                }
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 9
            y: 9
            spacing: 5

            Repeater {
                model: [0.36, 0.2, 0.24]

                delegate: SquircleRect {
                    required property real modelData

                    width: root.wide * 0.24
                    height: root.wide * 9 / 16 * modelData - 2
                    radius: 5
                    color: root.ink
                }
            }
        }
    }
}
