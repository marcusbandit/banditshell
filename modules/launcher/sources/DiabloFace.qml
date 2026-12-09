import QtQuick
import qs.config
import qs.components
import qs.services

FittedImage {
    id: root

    property real size: 32
    property bool busy: false

    width: root.size
    height: root.size
    source: Diablo.face
    fit: [0, 0, 1, 1, 0]
    colour: Appearance.colour.text

    SequentialAnimation on opacity {
        running: root.busy
        loops: Animation.Infinite
        alwaysRunToEnd: true

        NumberAnimation {
            to: 0.45
            duration: 700
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            to: 1
            duration: 700
            easing.type: Easing.InOutSine
        }
    }
}
