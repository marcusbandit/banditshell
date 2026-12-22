import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property string label: ""
    property bool on: false
    property real faceHeight: 96
    default property alias drawing: face.data

    readonly property color ink: root.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
    readonly property color faint: Qt.alpha(root.ink, 0.28)
    readonly property bool hovered: pointer.containsMouse
    readonly property bool keyable: root.enabled

    signal picked

    Accessible.role: Accessible.RadioButton
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.focusable: root.keyable
    Accessible.onPressAction: root.press()
    Accessible.onToggleAction: root.press()

    function press(): void {
        if (root.enabled)
            root.picked();
    }

    implicitHeight: root.faceHeight + words.height + Appearance.padding.normal * 2 + Appearance.padding.small
    height: implicitHeight

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.blend(pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill, Appearance.colour.chosen, lit.value)
        rim: root.on ? 0 : 1

        Follow {
            id: lit

            target: root.on ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    Item {
        id: face

        x: Appearance.padding.normal
        y: Appearance.padding.normal
        width: root.width - x * 2
        height: root.faceHeight
    }

    StyledText {
        id: words

        Accessible.ignored: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: face.y + face.height + Appearance.padding.small
        width: Math.min(implicitWidth, root.width - Appearance.padding.normal)
        elide: Text.ElideRight
        text: root.label
        font.weight: root.on ? Font.Bold : Font.Normal
        color: root.ink
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.press()
    }
}
