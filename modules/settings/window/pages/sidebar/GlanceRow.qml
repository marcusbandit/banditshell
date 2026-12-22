pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue

DrawnRow {
    id: root

    key: "sbGlance"

    below: Grid {
        id: grid

        readonly property real each: (width - spacing * (columns - 1)) / columns

        columns: grid.width < 330 ? 2 : 3
        spacing: Appearance.padding.small

        Repeater {
            model: Catalogue.options(root.row, SettingsState)

            delegate: Item {
                id: choice

                required property var modelData

                readonly property string where: choice.modelData[0]
                readonly property bool on: SettingsState.v("sbGlance") === choice.where
                readonly property color ink: choice.on ? Appearance.colour.onChosen : Appearance.colour.text
                readonly property bool keyable: root.enabled && !root.off

                function press(): void {
                    SettingsState.set("sbGlance", choice.where);
                }

                Accessible.role: Accessible.RadioButton
                Accessible.name: words.text
                Accessible.checkable: true
                Accessible.checked: choice.on
                Accessible.onPressAction: choice.press()

                width: grid.each
                height: 116

                SquircleRect {
                    anchors.fill: parent
                    color: tone.value
                    rim: choice.on ? 0 : 1
                }

                FollowColour {
                    id: tone

                    target: choice.on ? Appearance.colour.chosen : pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                    speed: Appearance.animation.revealSpeed
                }

                FocusMark {
                    id: ring

                    shown: choice.activeFocus
                    radius: Appearance.rounding.normal + ring.reach
                }

                Item {
                    id: screen

                    readonly property real rail: choice.where === "wide" ? 20 : 11

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 12
                    width: Math.min(parent.width - 24, 96)
                    height: 54

                    SquircleRect {
                        anchors.fill: parent
                        radius: 8
                        color: Qt.alpha(choice.ink, 0.08)
                        stroke: Qt.alpha(choice.ink, 0.3)
                        strokeWidth: 1
                    }

                    SquircleRect {
                        width: screen.rail
                        height: parent.height
                        radius: 0
                        topLeftRadius: 8
                        bottomLeftRadius: 8
                        color: Qt.alpha(choice.ink, 0.3)
                    }

                    SquircleRect {
                        visible: choice.where !== "off"
                        x: ({
                                rail: 3,
                                "rail top": 3,
                                top: (screen.width - width) / 2 + 5,
                                tabs: screen.rail,
                                wide: 3
                            })[choice.where] ?? 0
                        y: choice.where === "rail top" || choice.where === "top" ? 5 : parent.height - height - 6
                        width: ({
                                top: 30,
                                tabs: 18,
                                wide: 14
                            })[choice.where] ?? 5
                        height: ({
                                top: 8,
                                tabs: 10,
                                wide: 14
                            })[choice.where] ?? 18
                        radius: 2.5
                        color: choice.ink
                    }
                }

                StyledText {
                    id: words

                    Accessible.ignored: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: screen.y + screen.height
                    width: parent.width - 12
                    height: parent.height - y
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.size.small
                    text: choice.modelData[1]
                    color: choice.ink
                }

                MouseArea {
                    id: pointer

                    Accessible.ignored: true
                    anchors.fill: parent
                    enabled: !root.off
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: choice.press()
                }
            }
        }
    }
}
