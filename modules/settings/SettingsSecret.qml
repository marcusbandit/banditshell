pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.controls

Row {
    id: root

    Accessible.ignored: true

    property string text: ""
    property bool alarm: false
    property bool shown: false
    property real boxWidth: 200
    property real boxHeight: 32

    signal edited(string text)
    signal accepted(string text)

    readonly property alias editing: input.activeFocus

    function take(): void {
        input.forceActiveFocus();
    }

    spacing: 2

    Item {
        id: box

        anchors.verticalCenter: parent.verticalCenter
        width: root.boxWidth
        height: root.boxHeight

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
            stroke: input.activeFocus ? Appearance.colour.textDim : "transparent"
            strokeWidth: input.activeFocus ? Appearance.stroke.ring : 0
        }

        Icon {
            Accessible.role: Accessible.StaticText
            Accessible.name: "Caps lock is on"
            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter

            visible: input.activeFocus && Keymap.capsLock
            name: "keyboard_capslock"
            color: Appearance.colour.warning

            HoverTip {
                text: "caps lock is on"
            }
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: Appearance.padding.normal
            anchors.rightMargin: Appearance.padding.normal
            clip: true

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                visible: !root.shown && input.length > 0

                Repeater {
                    model: Math.min(input.length, 16)

                    delegate: SquircleRect {
                        required property int index

                        width: 9
                        height: 9
                        pill: "object"
                        color: root.alarm ? Appearance.colour.alarm : Appearance.colour.text
                        scale: grow.value

                        Follow {
                            id: grow

                            target: 1
                            speed: Appearance.animation.trackSpeed
                            epsilon: Appearance.animation.fadeEpsilon
                        }
                    }
                }
            }

            StyledText {
                Accessible.ignored: true
                Accessible.name: ""
                anchors.verticalCenter: parent.verticalCenter
                visible: root.shown && input.length > 0
                text: input.text
                color: Appearance.colour.text
                elide: Text.ElideRight
                width: parent.width
            }

            StyledText {
                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                visible: input.length === 0
                text: "password"
                color: Appearance.colour.textFaint
            }
        }

        Item {
            Accessible.role: Accessible.EditableText
            Accessible.name: root.Accessible.name || "Password"
            Accessible.description: "Typed text stays hidden"
            Accessible.editable: true
            Accessible.focused: input.activeFocus

            anchors.fill: parent
        }

        TextInput {
            id: input

            Accessible.role: Accessible.Client
            Accessible.ignored: true

            anchors.fill: parent
            opacity: 0
            text: root.text
            echoMode: TextInput.Password
            font.pixelSize: Appearance.font.size.small

            onTextEdited: root.edited(input.text)
            onAccepted: root.accepted(input.text)

            Keys.onEscapePressed: event => {
                input.focus = false;
                event.accepted = true;
            }
            onActiveFocusChanged: {
                if (activeFocus) {
                    Prompts.request(root);
                    Keymap.refresh();
                } else {
                    Prompts.release(root);
                }
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_CapsLock)
                    Qt.callLater(Keymap.refresh);
            }
        }

        MouseArea {
            Accessible.ignored: true
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }
    }

    SettingsTool {
        Accessible.name: [root.shown ? "Hide" : "Show", (root.Accessible.name || "password").replace(/^[A-Z](?=[a-z])/, first => first.toLowerCase())].join(" ")
        anchors.verticalCenter: parent.verticalCenter
        icon: root.shown ? "visibility_off" : "visibility"
        tip: root.shown ? "hide" : "show"
        onClicked: root.shown = !root.shown
    }

    Component.onDestruction: Prompts.release(root)
}
