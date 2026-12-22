import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

SquircleRect {
    id: root

    property var device: null
    property real size: 56
    property bool busy: false

    readonly property bool on: !!root.device?.connected
    readonly property bool charged: root.on && !!root.device?.batteryAvailable
    readonly property bool low: root.charged && root.device.battery < 0.2

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    pill: "object"
    color: Appearance.blend(Appearance.colour.fillStrong, Appearance.colour.chosen, lit.value)
    rim: root.on ? 0 : 1

    Follow {
        id: lit

        target: root.on ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    ProgressRing {
        anchors.centerIn: parent
        width: root.size + 12
        height: width
        visible: root.charged || root.busy
        value: root.charged ? root.device.battery : 0.25
        thickness: 3
        colour: root.low ? Appearance.colour.alarm : Appearance.colour.text
        rotation: root.busy && !root.charged ? turn.at * 45 : 0

        Timer {
            id: turn

            property int at: 0

            interval: 120
            repeat: true
            running: root.busy && root.visible && !Appearance.lessMotion
            onTriggered: turn.at = (turn.at + 1) % 8
        }
    }

    Icon {
        anchors.centerIn: parent
        name: Bluetooth.icon(root.device)
        fill: 1
        size: Math.round(root.size * 0.48)
        color: Appearance.blend(Appearance.colour.text, Appearance.colour.onChosen, lit.value)
    }
}
