import QtQuick
import qs.config
import qs.components

Row {
    id: root

    property color colour: Appearance.colour.textDim
    property real dot: 8
    property bool running: true

    spacing: Math.round(root.dot * 0.6)

    Repeater {
        model: 3

        delegate: SquircleRect {
            id: dot

            required property int index
            property real lift: 0

            width: root.dot
            height: root.dot
            pill: "object"
            color: root.colour
            opacity: 0.45 + dot.lift * 0.55
            transform: Translate {
                y: Math.round(root.dot / 4 - dot.lift * root.dot / 2)
            }

            SequentialAnimation on lift {
                running: root.running && root.visible
                loops: Animation.Infinite

                PauseAnimation {
                    duration: dot.index * 140
                }

                NumberAnimation {
                    from: 0
                    to: 1
                    duration: 420
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    from: 1
                    to: 0
                    duration: 420
                    easing.type: Easing.InOutQuad
                }

                PauseAnimation {
                    duration: (2 - dot.index) * 140
                }
            }
        }
    }
}
