pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

Item {
    id: root

    property bool joinedTop: false
    property bool joinedBottom: false

    readonly property var row: Places.rowFor("aiBackend")
    readonly property bool off: !!root.row.dis(SettingsState)
    readonly property var marks: ({
            ollama: "computer",
            claude: "terminal",
            codex: "code",
            openai: "cloud"
        })
    readonly property var options: Catalogue.options(root.row, SettingsState)
    readonly property int columns: root.width >= 560 ? 4 : 2

    width: parent ? parent.width : 0
    implicitHeight: Math.ceil(root.options.length / root.columns) * 122 - 2
    opacity: root.off ? Appearance.opacity.disabled : 1
    enabled: !root.off

    Accessible.role: Accessible.Grouping
    Accessible.name: Catalogue.labelOf(root.row)

    Repeater {
        model: root.options

        delegate: SettingsTile {
            id: card

            required property var modelData
            required property int index

            readonly property var words: String(card.modelData[1]).split(", ")
            readonly property bool on: SettingsState.v("aiBackend") === card.modelData[0]
            readonly property color ink: card.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
            readonly property int spot: card.index % root.columns
            readonly property int line: Math.floor(card.index / root.columns)
            readonly property bool keyable: !root.off

            function press(): void {
                SettingsState.set("aiBackend", card.modelData[0]);
            }

            Accessible.role: Accessible.RadioButton
            Accessible.name: String(card.modelData[1])
            Accessible.checkable: true
            Accessible.checked: card.on
            Accessible.onPressAction: card.press()
            Accessible.onToggleAction: card.press()

            width: (root.width - (root.columns - 1) * 2) / root.columns
            height: 120
            x: card.spot * (card.width + 2)
            y: card.line * 122
            joinedLeft: card.spot > 0
            joinedRight: card.spot < root.columns - 1
            joinedTop: root.joinedTop || card.line > 0
            joinedBottom: root.joinedBottom || card.index + root.columns < root.options.length
            color: card.on ? Appearance.colour.chosen : touch.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill

            FocusMark {
                shown: card.activeFocus
            }

            MouseArea {
                id: touch

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton)
                        card.press();
                    else if (SettingsState.offersReset("aiBackend"))
                        SettingsView.askMenuAt(card, mouse.x, mouse.y, [
                            {
                                icon: "restart_alt",
                                label: "Reset to default",
                                run: () => SettingsState.reset("aiBackend")
                            }
                        ], -1);
                }
            }

            Column {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 16
                spacing: 4

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.marks[card.modelData[0]] ?? "dns"
                    fill: card.on ? 1 : 0
                    size: SettingsLook.glyph
                    color: card.ink
                }

                StyledText {
                    Accessible.ignored: true
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: card.words[0].replace(" compatible", "")
                    elide: Text.ElideRight
                    font.weight: Font.DemiBold
                    color: card.ink
                }

                StyledText {
                    Accessible.ignored: true
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Catalogue.sentence(card.words[1] ?? "")
                    elide: Text.ElideRight
                    color: card.on ? card.ink : Appearance.colour.textDim
                }
            }
        }
    }
}
