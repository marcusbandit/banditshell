import QtQuick
import qs.config

Item {
    id: root

    Accessible.role: Accessible.CheckBox
    Accessible.focusable: root.keyable
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onPressAction: root.pressFromTree()
    Accessible.onToggleAction: root.pressFromTree()

    property bool checked: false

    signal toggled

    property bool keyable: true

    property real zoom: 1
    property color hue: Appearance.colour.chosen
    property color ink: Appearance.colour.onChosen

    function press(): void {
        root.toggled();
    }

    function pressFromTree(): void {
        if (root.enabled)
            root.press();
    }

    implicitWidth: Math.round(Appearance.sizes.toggleWidth * root.zoom)
    implicitHeight: Math.round(Appearance.sizes.toggleHeight * root.zoom)

    Follow {
        id: lit

        target: root.checked ? 1 : 0
        speed: Appearance.animation.snapSpeed
        epsilon: 0.01
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        pill: "place"
        color: Appearance.blend(Appearance.colour.fill, root.hue, lit.value)
        stroke: Appearance.blend(Appearance.colour.textFaint, root.hue, lit.value)
        strokeWidth: Appearance.stroke.ring
    }

    FocusMark {
        shown: root.activeFocus
        pill: "place"
    }

    SquircleRect {
        id: knob

        readonly property real gap: Appearance.stroke.ring + Math.max(1, Math.round(root.height / 18))

        y: knob.gap
        x: knob.gap + (root.width - knob.width - knob.gap * 2) * lit.value
        width: root.height - knob.gap * 2
        height: width
        pill: "object"
        color: Appearance.blend(Appearance.colour.textDim, root.ink, lit.value)
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -Appearance.padding.small
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
