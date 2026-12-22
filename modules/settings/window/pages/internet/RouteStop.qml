import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SquircleRect {
    id: root

    property real centre: 0
    property real size: 72
    property string icon: ""
    property int bars: 0
    property bool on: false

    x: root.centre - root.size / 2
    width: root.size
    height: root.size
    pill: "object"
    color: Appearance.blend(Appearance.colour.fillStrong, Appearance.colour.chosen, lit.value)
    rim: root.on ? 0 : 1

    readonly property color ink: Appearance.blend(Appearance.colour.textDim, Appearance.colour.onChosen, lit.value)

    Follow {
        id: lit

        target: root.on ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    Icon {
        anchors.centerIn: parent
        visible: root.icon !== ""
        name: root.icon
        fill: 1
        size: Math.round(root.size * 0.46)
        color: root.ink
    }

    SettingsBars {
        anchors.centerIn: parent
        visible: root.icon === ""
        lit: root.bars
        barWidth: Math.round(root.size * 0.085)
        step: root.size * 0.105
        round: 2
        spacing: Math.round(root.size * 0.05)
        colour: root.ink
    }
}
