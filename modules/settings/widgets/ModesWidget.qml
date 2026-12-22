pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../catalogue.js" as Catalogue

Grid {
    id: root

    property var row: ({})

    readonly property string mode: SettingsState.v("mode")
    readonly property var modes: Catalogue.MODES.filter(m => m.id !== "none")
    readonly property real cell: (root.width - (root.columns - 1) * root.spacing) / root.columns

    function pick(mode: var): void {
        const off = root.mode === mode.id;
        SettingsState.setMode(off ? "none" : mode.id);
        SettingsView.drop(off ? "back to everything as set" : `${mode.name} mode on`, mode.icon);
    }

    width: parent ? parent.width : 0
    columns: 2
    spacing: SettingsLook.gap

    Repeater {
        model: root.modes

        delegate: Item {
            id: mode

            required property var modelData
            required property int index

            readonly property bool on: root.mode === mode.modelData.id
            readonly property color ink: mode.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
            readonly property var changes: Object.keys(mode.modelData.set).map(k => Catalogue.modeChange(k, mode.modelData.set[k]))
            readonly property bool keyable: true

            function press(): void {
                root.pick(mode.modelData);
            }

            Accessible.role: Accessible.CheckBox
            Accessible.name: `${name.text}, ${mode.changes.map(c => c.text).join(", ")}`
            Accessible.checkable: true
            Accessible.checked: mode.on
            Accessible.focusable: true
            Accessible.onPressAction: mode.press()
            Accessible.onToggleAction: mode.press()

            width: root.cell
            height: 64 + root.modes.filter((m, i) => Math.floor(i / 2) === Math.floor(mode.index / 2)).reduce((most, m) => Math.max(most, Object.keys(m.set).length), 0) * 28 + 12

            FocusMark {
                shown: mode.activeFocus
            }

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.normal
                color: Appearance.blend(tap.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill, Appearance.colour.chosen, lit.value)
                rim: mode.on ? 0 : 0.7

                Follow {
                    id: lit

                    target: mode.on ? 1 : 0
                    speed: Appearance.animation.revealSpeed
                    epsilon: Appearance.animation.fadeEpsilon
                    startsAtTarget: true
                }
            }

            Icon {
                id: glyph

                x: 16
                y: 18
                name: mode.modelData.icon
                size: 24
                fill: mode.on ? 1 : 0
                color: mode.ink
            }

            StyledText {
                id: name

                Accessible.ignored: true
                x: glyph.x + glyph.width + 10
                width: mode.width - x - 12
                anchors.verticalCenter: glyph.verticalCenter
                text: Catalogue.sentence(mode.modelData.name)
                elide: Text.ElideRight
                font.weight: Font.DemiBold
                color: mode.ink
            }

            Column {
                x: 16
                y: 60

                Repeater {
                    model: mode.changes

                    delegate: Item {
                        id: change

                        required property var modelData

                        width: mode.width - 28
                        height: 28

                        Icon {
                            id: sign

                            x: 3
                            anchors.verticalCenter: parent.verticalCenter
                            name: change.modelData.icon
                            size: 18
                            color: mode.ink
                            opacity: 0.72
                        }

                        StyledText {
                            Accessible.ignored: true
                            x: glyph.width + 10
                            width: parent.width - x
                            anchors.verticalCenter: parent.verticalCenter
                            text: change.modelData.text
                            elide: Text.ElideRight
                            color: mode.ink
                            opacity: 0.72
                        }
                    }
                }
            }

            MouseArea {
                id: tap

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mode.press()
            }
        }
    }
}
