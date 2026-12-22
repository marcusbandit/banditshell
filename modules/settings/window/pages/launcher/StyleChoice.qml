pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../places.js" as Places

Item {
    id: root

    readonly property var row: Places.rowFor("concept")
    readonly property string value: SettingsState.v("concept")

    width: parent ? parent.width : 0
    implicitHeight: 212

    Accessible.role: Accessible.Grouping
    Accessible.name: "Style"

    component Style: SettingsTile {
        id: style

        required property string choice
        required property string title
        default property alias drawing: stage.data

        readonly property bool on: root.value === style.choice
        readonly property color ink: style.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
        readonly property color pale: Qt.alpha(style.ink, 0.28)
        readonly property bool keyable: true

        function press(): void {
            SettingsState.set("concept", style.choice);
        }

        Accessible.role: Accessible.RadioButton
        Accessible.name: style.title
        Accessible.checkable: true
        Accessible.checked: style.on
        Accessible.onPressAction: style.press()
        Accessible.onToggleAction: style.press()

        width: (root.width - SettingsLook.gap) / 2
        height: root.height
        rim: style.on ? 0 : 0.7
        color: style.on ? Appearance.colour.chosen : touch.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill

        FocusMark {
            shown: style.activeFocus
        }

        MouseArea {
            id: touch

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton)
                    style.press();
                else if (SettingsState.offersReset("concept"))
                    SettingsView.askMenuAt(style, mouse.x, mouse.y, [
                        {
                            icon: "restart_alt",
                            label: "Reset to default",
                            run: () => SettingsState.reset("concept")
                        }
                    ], -1);
            }
        }

        Item {
            id: stage

            anchors.horizontalCenter: parent.horizontalCenter
            y: 20
            width: Math.min(parent.width - 40, 220)
            height: 132
        }

        StyledText {
            Accessible.ignored: true
            anchors.horizontalCenter: parent.horizontalCenter
            y: 166
            text: style.title
            font.weight: Font.DemiBold
            color: style.ink
        }
    }

    component Line: Item {
        id: line

        required property color ink
        property real share: 0.6

        height: 14

        SquircleRect {
            id: dot

            width: 14
            height: 14
            radius: 4
            color: line.ink
        }

        SquircleRect {
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            width: (line.width - x) * line.share
            height: 6
            pill: "place"
            color: line.ink
        }
    }

    Style {
        id: list

        choice: "list"
        title: "List"

        SquircleRect {
            width: parent.width
            height: 28
            radius: Appearance.rounding.small
            color: list.pale

            Icon {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                size: 16
                color: list.ink
            }
        }

        Repeater {
            model: [0.7, 0.45, 0.6, 0.35]

            delegate: Line {
                required property real modelData
                required property int index

                x: 8
                y: 42 + index * 24
                width: parent.width - 16
                share: modelData
                ink: index === 0 ? list.ink : list.pale
            }
        }
    }

    Style {
        id: alphabet

        x: width + SettingsLook.gap
        choice: "alphabet"
        title: "Alphabet"

        Repeater {
            model: ["A", "", "B", "", "C"]

            delegate: Item {
                id: entry

                required property string modelData
                required property int index

                y: entry.index * 27
                width: parent.width - 32
                height: 24

                StyledText {
                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    text: entry.modelData
                    font.weight: Font.Bold
                    color: alphabet.ink
                }

                Line {
                    x: 26
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 26
                    share: [0.7, 0.5, 0.62, 0.4, 0.55][entry.index]
                    ink: entry.index === 0 ? alphabet.ink : alphabet.pale
                }
            }
        }

        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Repeater {
                model: 12

                delegate: SquircleRect {
                    required property int index

                    width: index === 3 ? 14 : 8
                    height: 5
                    anchors.right: parent?.right
                    pill: "place"
                    color: index === 3 ? alphabet.ink : alphabet.pale
                }
            }
        }
    }
}
