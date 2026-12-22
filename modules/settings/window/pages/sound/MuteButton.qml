import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SquircleRect {
    id: root

    property string icon: ""
    property string label: ""
    property bool on: true
    property real size: 56

    signal clicked

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.onPressAction: root.clicked()
    Accessible.onToggleAction: root.clicked()

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    pill: "object"
    color: Appearance.blend(press.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong, Appearance.colour.chosen, lit.value)
    rim: root.on ? 0 : 1

    Follow {
        id: lit

        target: root.on ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        fill: 1
        size: Math.round(root.size * 0.48)
        color: Appearance.blend(Appearance.colour.textDim, Appearance.colour.onChosen, lit.value)
    }

    MouseArea {
        id: press

        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
