import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    Accessible.ignored: true

    property string text: ""
    property string placeholder: ""
    property bool mono: false
    property bool masked: false
    property bool alarm: false
    property bool steps: false
    property string pick: ""
    property bool framed: false
    property color placeholderColour: Appearance.colour.textFaint

    signal committed(string text)
    signal accepted(string text)
    signal stepped(int by)

    readonly property alias editing: input.activeFocus
    readonly property string draft: input.text

    function clear(): void {
        input.text = "";
        input.text = Qt.binding(() => root.text);
    }

    implicitWidth: 200
    implicitHeight: 32

    function choose(chosen: string): void {
        input.text = chosen;
        root.committed(chosen);
        input.text = Qt.binding(() => root.text);
        input.focus = false;
    }

    function take(): void {
        input.forceActiveFocus();
        input.selectAll();
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.small
        color: Appearance.colour.fillStrong
        stroke: root.alarm ? Appearance.colour.alarm : input.activeFocus ? Appearance.colour.textDim : root.framed ? Appearance.colour.textFaint : "transparent"
        strokeWidth: root.alarm || input.activeFocus || root.framed ? Appearance.stroke.ring : 0
    }

    Item {
        Accessible.role: Accessible.EditableText
        Accessible.ignored: !root.masked
        Accessible.name: root.Accessible.name || root.placeholder
        Accessible.description: "Password, text stays hidden"
        Accessible.editable: true
        Accessible.focused: input.activeFocus

        anchors.fill: parent
        visible: root.masked
    }

    TextInput {
        id: input

        Accessible.role: root.masked ? Accessible.Client : Accessible.EditableText
        Accessible.ignored: root.masked
        Accessible.name: root.Accessible.name || root.placeholder
        Accessible.description: root.placeholder

        anchors.fill: parent
        anchors.leftMargin: Appearance.padding.normal
        anchors.rightMargin: Appearance.padding.normal
        verticalAlignment: TextInput.AlignVCenter
        clip: true

        text: root.text
        font.family: root.mono ? Appearance.sizes.filesTerminalFont : Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        renderType: Text.NativeRendering
        color: Appearance.colour.text
        selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
        selectedTextColor: Appearance.colour.text
        echoMode: root.masked ? TextInput.Password : TextInput.Normal

        onActiveFocusChanged: {
            if (activeFocus)
                Prompts.request(root);
            else {
                Prompts.release(root);
                if (input.text !== root.text)
                    root.committed(input.text);
            }
        }

        onAccepted: {
            const chosen = root.pick || input.text;
            root.choose(chosen);
            root.accepted(chosen);
        }

        Keys.onUpPressed: event => {
            event.accepted = root.steps;
            if (root.steps)
                root.stepped(-1);
        }

        Keys.onDownPressed: event => {
            event.accepted = root.steps;
            if (root.steps)
                root.stepped(1);
        }

        Keys.onEscapePressed: event => {
            input.text = Qt.binding(() => root.text);
            input.focus = false;
            event.accepted = true;
        }

        StyledText {
            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            visible: !input.text
            text: root.placeholder
            color: root.placeholderColour
            elide: Text.ElideRight
            width: parent.width
        }
    }

    Component.onDestruction: Prompts.release(root)
}
