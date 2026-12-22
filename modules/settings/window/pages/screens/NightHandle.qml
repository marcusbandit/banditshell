import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "evening.js" as Evening
import "../../../places.js" as Places

Item {
    id: root

    property string setting: ""
    property string label: ""
    property real room: 0
    property int minutes: 0
    property bool shown: true
    property bool still: false
    property bool closing: false
    property var row: Places.rowFor(root.setting)

    readonly property bool keyable: root.shown && !root.still
    readonly property string adjusts: "horizontal"
    readonly property real at: (root.closing ? Evening.endPlaceOf(root.minutes) : Evening.placeOf(root.minutes)) * root.room

    function adjust(steps: int): void {
        SettingsState.set(root.setting, Evening.turn(root.minutes + steps * 15));
    }

    Accessible.role: Accessible.Slider
    Accessible.name: root.label
    Accessible.focusable: root.keyable
    Accessible.ignored: !root.shown
    Accessible.onIncreaseAction: root.adjust(1)
    Accessible.onDecreaseAction: root.adjust(-1)

    x: Math.max(0, Math.min(root.room - width, root.at - width / 2))
    width: tag.width
    height: 124
    opacity: root.shown ? 1 : 0
    enabled: root.keyable

    PageSetting {
        Accessible.ignored: true
        anchors.fill: parent
        headed: false
        row: root.row
        z: -1
    }

    SquircleRect {
        id: tag

        width: words.implicitWidth + 16
        height: 28
        radius: Appearance.rounding.small
        color: root.still ? Appearance.colour.fillStrong : Appearance.colour.chosen

        FocusMark {
            shown: root.activeFocus
        }

        StyledText {
            id: words

            Accessible.ignored: true
            anchors.centerIn: parent
            text: SettingsState.minuteText(root.minutes)
            font.weight: Font.DemiBold
            color: root.still ? Appearance.colour.text : Appearance.colour.onChosen
        }
    }

    SquircleRect {
        x: root.at - root.x - width / 2
        y: 28
        width: root.still ? 2 : 4
        height: 92
        color: root.still ? Appearance.colour.textDim : Appearance.colour.chosen
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPositionChanged: mouse => {
            if (pointer.pressed)
                SettingsState.set(root.setting, Evening.dragged(root.mapToItem(root.parent, mouse.x, 0).x / root.room, 15, root.closing));
        }
    }
}
