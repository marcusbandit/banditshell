pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

Item {
    id: root

    property var row: ({})

    readonly property int columns: root.width < 360 ? 2 : root.width < 520 ? 3 : 4
    readonly property real gap: Appearance.padding.small

    implicitWidth: parent ? parent.width : 0
    implicitHeight: grid.implicitHeight

    Grid {
        id: grid

        columns: root.columns
        spacing: root.gap

        Repeater {
            model: root.row.layer ?? []

            delegate: Item {
                id: chip

                required property var modelData

                Accessible.role: Accessible.CheckBox
                Accessible.name: Catalogue.labelOf(chip.modelData)
                Accessible.checkable: true
                Accessible.checked: chip.on
                Accessible.onPressAction: chip.flip()
                Accessible.onToggleAction: chip.flip()

                function flip(): void {
                    if (!chip.off)
                        SettingsState.set(chip.modelData.k, !chip.on);
                }

                readonly property bool on: !!SettingsState.v(chip.modelData.k)
                readonly property bool off: !!chip.modelData.dis?.(SettingsState)
                readonly property color ink: chip.on ? Appearance.colour.onChosen : Appearance.colour.textDim

                width: (root.width - root.gap * (root.columns - 1)) / root.columns
                height: 92
                opacity: chip.off ? 0.45 : 1

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * 0.8
                    color: chip.on ? Appearance.colour.chosen : press.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.tile
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    spacing: 6

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: chip.modelData.icon
                        fill: chip.on ? 1 : 0
                        size: Appearance.icon.normal * 1.2
                        color: chip.ink
                    }

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Catalogue.labelOf(chip.modelData)
                        color: chip.ink
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    enabled: !chip.off
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: SettingsView.hovered = chip.modelData
                    onClicked: chip.flip()
                }
            }
        }
    }
}
