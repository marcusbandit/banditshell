pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

DrawnRow {
    id: root

    key: "persistent"

    StyledText {
        Accessible.ignored: true
        anchors.verticalCenter: parent.verticalCenter
        text: SettingsState.v("persistent")
    }

    below: Item {
        id: marks

        readonly property int count: SettingsState.v("persistent")
        readonly property real gap: 6
        readonly property real each: (width - marks.gap * 9) / 10
        readonly property bool keyable: root.enabled
        readonly property string adjusts: "horizontal"

        function adjust(steps: int): void {
            SettingsState.set("persistent", Math.max(1, Math.min(10, marks.count + steps)));
        }

        Accessible.role: Accessible.Slider
        Accessible.name: root.label
        Accessible.description: `${marks.count}`
        Accessible.onIncreaseAction: marks.adjust(1)
        Accessible.onDecreaseAction: marks.adjust(-1)

        implicitHeight: 40

        FocusMark {
            id: ring

            shown: marks.activeFocus
            radius: 12 + ring.reach
        }

        Repeater {
            model: 10

            delegate: Item {
                id: mark

                required property int index

                readonly property bool on: mark.index < marks.count

                x: mark.index * (marks.each + marks.gap)
                width: marks.each
                height: marks.height

                SquircleRect {
                    anchors.fill: parent
                    radius: 12
                    color: tone.value
                    rim: mark.on ? 0 : 1
                }

                FollowColour {
                    id: tone

                    target: mark.on ? Appearance.colour.chosen : pointer.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fill
                    speed: Appearance.animation.revealSpeed
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.centerIn: parent
                    text: mark.index + 1
                    color: mark.on ? Appearance.colour.onChosen : Appearance.colour.textDim
                }

                MouseArea {
                    id: pointer

                    Accessible.ignored: true
                    x: -marks.gap / 2
                    width: parent.width + marks.gap
                    height: parent.height
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsState.set("persistent", mark.index + 1)
                }
            }
        }
    }
}
