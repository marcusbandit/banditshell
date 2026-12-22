import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    readonly property real plate: Math.min(560, root.width - Appearance.padding.large)

    visible: slide.value < 0.999

    Follow {
        id: slide

        target: SettingsView.pin ? 0 : 1
        speed: Appearance.animation.revealSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colour.scrim
        opacity: 1 - slide.value
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        enabled: !!SettingsView.pin
        onClicked: SettingsView.unpin()
        onWheel: wheel => wheel.accepted = true
    }

    SquircleRect {
        x: root.width - (width + 12) * (1 - slide.value)
        y: 12
        width: root.plate
        height: root.height - 24
        radius: Appearance.rounding.large
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.06)

        MouseArea {
            Accessible.ignored: true
            anchors.fill: parent
        }

        SettingsPane {
            anchors.fill: parent
            anchors.margins: Appearance.padding.large
        }
    }
}
