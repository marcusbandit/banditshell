pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue

PageControl {
    id: root

    readonly property var options: Catalogue.options(root.row, SettingsState)

    readonly property var icons: ({
            saver: "energy_savings_leaf",
            balanced: "balance",
            fast: "speed"
        })

    key: "profile"
    headed: false

    Row {
        width: parent.width
        spacing: SettingsLook.gap

        Repeater {
            model: root.options

            delegate: Item {
                id: tile

                required property var modelData

                readonly property bool on: Catalogue.same(tile.modelData[0], root.value)
                readonly property color ink: tile.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
                readonly property bool keyable: true

                function press(): void {
                    root.set(tile.modelData[0]);
                }

                Accessible.role: Accessible.RadioButton
                Accessible.name: tile.modelData[1]
                Accessible.checkable: true
                Accessible.checked: tile.on
                Accessible.onPressAction: tile.press()

                width: (root.width - SettingsLook.gap * (root.options.length - 1)) / root.options.length
                height: 96

                FocusMark {
                    shown: tile.activeFocus
                }

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal
                    color: tile.on ? Appearance.colour.chosen : hand.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                    rim: tile.on ? 0 : 0.7
                }

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 18
                    name: root.icons[tile.modelData[0]] ?? "bolt"
                    fill: 1
                    size: 32
                    color: tile.ink
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 58
                    text: tile.modelData[1]
                    font.weight: tile.on ? Font.Bold : Font.Normal
                    color: tile.ink
                }

                MouseArea {
                    id: hand

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tile.press()
                }
            }
        }
    }
}
