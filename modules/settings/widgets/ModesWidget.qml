pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../catalogue.js" as Catalogue

Column {
    id: root

    property var row: ({})

    readonly property string mode: SettingsState.v("mode")
    readonly property int columns: SettingsView.tiny ? 3 : 5
    readonly property real cell: (root.width - (root.columns - 1) * Appearance.padding.small) / root.columns

    width: parent ? parent.width : 0
    topPadding: Appearance.padding.small

    HoverHandler {
        onHoveredChanged: if (hovered)
            SettingsView.hovered = root.row
    }

    Grid {
        columns: root.columns
        spacing: Appearance.padding.small
        bottomPadding: Appearance.padding.small

        Repeater {
            model: Catalogue.MODES

            delegate: Item {
                id: mode

                Accessible.role: Accessible.RadioButton
                Accessible.name: mode.modelData.name
                Accessible.checkable: true
                Accessible.checked: mode.on
                Accessible.onPressAction: mode.press()
                Accessible.onToggleAction: mode.press()

                function press(): void {
                    SettingsState.setMode(mode.modelData.id);
                    const n = Object.keys(Modes.was).length;
                    SettingsView.drop(mode.modelData.id === "none" ? "back to everything as set" : `${mode.modelData.id} mode · ${n} ${n === 1 ? "setting" : "settings"} changed`, mode.modelData.icon);
                }

                required property var modelData

                readonly property bool on: root.mode === mode.modelData.id

                width: root.cell
                height: Appearance.padding.card * 2 + Appearance.icon.large + 4 + 4 + Appearance.font.line.small

                FollowColour {
                    id: tone

                    target: tap.pressed && !mode.on ? Appearance.colour.fillStronger : hover.hovered && !mode.on ? Appearance.colour.fillStrong : Appearance.colour.fill
                    speed: Appearance.animation.revealSpeed
                }

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.large
                    color: tone.value

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.large
                        color: Appearance.colour.chosen
                        visible: mode.on
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: mode.modelData.icon
                        size: Appearance.icon.large
                        fill: mode.on ? 1 : 0
                        color: mode.on ? Appearance.colour.onChosen : Appearance.colour.textFaint
                        bottomPadding: 4
                    }

                    StyledText {
                        Accessible.ignored: true
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: mode.modelData.name
                        color: mode.on ? Appearance.colour.onChosen : hover.hovered ? Appearance.colour.text : Appearance.colour.textDim
                    }
                }

                HoverHandler {
                    id: hover
                }

                MouseArea {
                    id: tap

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mode.press()
                }
            }
        }
    }
}
