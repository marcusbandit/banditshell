import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    readonly property alias editing: input.activeFocus

    signal stepped(int by)
    signal accepted

    implicitHeight: 44

    function take(text: string): void {
        input.forceActiveFocus();
        if (text)
            input.insert(input.length, text);
    }

    function leave(): void {
        input.text = "";
        input.focus = false;
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: input.activeFocus ? Appearance.colour.fillStrong : Appearance.colour.fill
        rim: 1
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    Icon {
        id: glass

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
    }

    TextInput {
        id: input

        Accessible.role: Accessible.EditableText
        Accessible.name: prompt.text

        anchors.fill: parent
        anchors.leftMargin: glass.x + glass.width + Appearance.padding.normal
        anchors.rightMargin: 48
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        renderType: Text.NativeRendering
        color: Appearance.colour.text
        selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
        selectedTextColor: Appearance.colour.text
        text: SettingsView.query
        onTextEdited: SettingsView.query = input.text
        onTextChanged: if (SettingsView.query !== input.text)
            SettingsView.query = input.text
        onAccepted: root.accepted()
        Keys.onUpPressed: root.stepped(-1)
        Keys.onDownPressed: root.stepped(1)
        Keys.onEscapePressed: event => {
            root.leave();
            event.accepted = true;
        }

        StyledText {
            id: prompt

            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            visible: !input.text
            text: "What do you want to change?"
            color: Appearance.colour.textDim
            elide: Text.ElideRight
        }
    }

    SettingsTool {
        Accessible.name: "Clear"
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        icon: "close"
        onClicked: root.leave()
    }

    Connections {
        target: SettingsView

        function onQueryChanged(): void {
            if (input.text !== SettingsView.query)
                input.text = SettingsView.query;
        }
    }
}
