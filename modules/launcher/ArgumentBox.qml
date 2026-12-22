import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property var argument: null
    property string text: ""
    property string completion: ""
    property bool missing: false
    property real widest: 0
    readonly property alias input: input
    readonly property bool focused: input.activeFocus

    signal edited(string text)
    signal pressed(var event)

    implicitWidth: Math.max(placeholder.implicitWidth, input.contentWidth + (ghost.visible ? ghost.implicitWidth : 0)) + Appearance.padding.normal * 2
    width: root.widest > 0 ? Math.min(root.implicitWidth, root.widest) : root.implicitWidth
    clip: true
    implicitHeight: input.implicitHeight + Appearance.padding.small * 2

    function focusEnd(): void {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.small
        color: root.focused ? Appearance.colour.fillStrong : Appearance.colour.fill
        strokeWidth: root.missing || root.focused ? 1 : 0
        stroke: root.missing ? Appearance.colour.alarm : Appearance.colour.separator
    }

    TextInput {
        id: input

        Accessible.role: Accessible.EditableText
        Accessible.name: placeholder.text
        Accessible.editable: true
        Accessible.focusable: true

        x: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(1, Math.min(contentWidth, root.width - Appearance.padding.normal * 2))
        text: root.text
        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.normal
        renderType: Text.NativeRendering
        color: Appearance.colour.text
        selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
        selectedTextColor: Appearance.colour.text
        cursorVisible: activeFocus

        onTextEdited: root.edited(input.text)
        Keys.onPressed: event => root.pressed(event)
    }

    StyledText {
        id: ghost

        Accessible.ignored: true

        anchors.left: input.right
        anchors.verticalCenter: parent.verticalCenter
        visible: input.activeFocus && text !== ""
        text: root.completion
        font.pixelSize: Appearance.font.size.normal
        color: Appearance.colour.textFaint
    }

    StyledText {
        id: placeholder

        Accessible.ignored: true

        x: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        visible: !input.text
        width: root.width - Appearance.padding.normal * 2
        text: root.argument?.placeholder ?? ""
        font.pixelSize: Appearance.font.size.normal
        color: Appearance.colour.textFaint
        elide: Text.ElideRight
    }
}
