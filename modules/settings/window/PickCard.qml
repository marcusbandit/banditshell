import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property string label: ""
    property bool on: false
    property bool available: true
    property real inset: 6
    property real drawn: 96
    default property alias face: face.data

    readonly property bool hovered: pointer.containsMouse
    readonly property bool keyable: root.enabled
    readonly property real round: Appearance.rounding.normal
    readonly property color ink: Appearance.blend(Appearance.colour.text, Appearance.colour.onChosen, lit.value)

    signal picked(real x, real y)

    Accessible.role: Accessible.RadioButton
    Accessible.name: root.label
    Accessible.description: root.available ? "" : "Not available"
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.focusable: root.keyable
    Accessible.onPressAction: root.press()
    Accessible.onToggleAction: root.press()

    function press(): void {
        if (root.enabled)
            root.picked(root.width / 2, root.height / 2);
    }

    implicitHeight: root.drawn + root.inset * 2 + (words.visible ? words.height + Appearance.padding.small : 0)
    height: implicitHeight
    opacity: root.available && root.enabled ? 1 : Appearance.opacity.disabled

    FocusMark {
        shown: root.activeFocus
    }

    Follow {
        id: lit

        target: root.on ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        radius: root.round
        color: Appearance.blend(pointer.pressed ? Appearance.colour.fillStronger : root.hovered ? Appearance.colour.fillStrong : Appearance.colour.fill, Appearance.colour.chosen, lit.value)
        rim: 0.7 * (1 - lit.value)
    }

    Item {
        id: face

        x: root.inset
        y: root.inset
        width: root.width - root.inset * 2
        height: root.drawn
    }

    StyledText {
        id: words

        Accessible.ignored: true
        visible: root.label !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.inset + root.drawn + Appearance.padding.small / 2
        width: Math.min(implicitWidth, root.width - root.inset * 2)
        text: root.label
        elide: Text.ElideRight
        font.weight: root.on ? Font.Bold : Font.Normal
        color: root.ink
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.picked(mouse.x, mouse.y)
    }
}
