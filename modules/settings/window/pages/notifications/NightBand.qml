pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../places.js" as Places
import "night.js" as Night

Item {
    id: root

    readonly property int from: SettingsState.v("nightFrom")
    readonly property int to: SettingsState.v("nightTo")
    readonly property bool on: !!SettingsState.v("dndNightly")
    readonly property real thumb: 28
    readonly property real travel: Math.max(1, root.width - root.thumb)

    function xOf(minutes: real): real {
        return root.thumb / 2 + Night.shareOf(minutes) * root.travel;
    }

    function put(next: var): void {
        const ends = [["nightFrom", next.from], ["nightTo", next.to]];
        for (const [key, value] of next.from === root.to ? ends.reverse() : ends)
            SettingsState.set(key, value);
    }

    height: 84

    WallClock {
        id: clock

        precision: WallClock.Minutes
    }

    SquircleRect {
        id: line

        y: 10
        width: root.width
        height: root.thumb
        pill: "place"
        color: Appearance.colour.fillStrong
    }

    Repeater {
        model: Night.pieces(root.from, root.to)

        delegate: SquircleRect {
            id: piece

            required property var modelData
            required property int index

            readonly property bool starts: piece.modelData.at > 0
            readonly property bool ends: piece.modelData.at + piece.modelData.width < 1

            x: piece.starts ? piece.modelData.at * root.travel : 0
            y: line.y
            width: (piece.ends ? (piece.modelData.at + piece.modelData.width) * root.travel + root.thumb : root.width) - x
            height: line.height
            pill: "place"
            color: root.on ? Appearance.colour.chosen : Appearance.colour.fillStronger
        }
    }

    MouseArea {
        id: slide

        property real grabbed: 0
        property var start: ({
                from: 0,
                to: 0
            })

        Accessible.ignored: true
        x: 0
        y: line.y - 6
        width: root.width
        height: line.height + 12
        enabled: root.on
        preventStealing: true
        cursorShape: slide.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: mouse => {
            mouse.accepted = Night.inside((mouse.x - root.thumb / 2) / root.travel, root.from, root.to);
            slide.grabbed = mouse.x;
            slide.start = {
                from: root.from,
                to: root.to
            };
        }
        onPositionChanged: mouse => {
            if (slide.pressed)
                root.put(Night.shifted(slide.start.from, slide.start.to, (mouse.x - slide.grabbed) / root.travel * Night.DAY));
        }
    }

    Handle {
        row: Places.rowFor("nightFrom")
        minutes: root.from
        icon: "bedtime"
        onWanted: at => root.put(Night.held("from", at, root.from, root.to))
    }

    Handle {
        row: Places.rowFor("nightTo")
        minutes: root.to
        icon: "wb_twilight"
        onWanted: at => root.put(Night.held("to", at, root.from, root.to))
    }

    Repeater {
        model: 5

        delegate: Item {
            id: hour

            required property int index

            readonly property int minutes: Night.wrap(Night.NOON + hour.index * 360)

            x: root.thumb / 2 + hour.index / 4 * root.travel
            y: line.y + line.height + 6

            SquircleRect {
                x: -width / 2
                width: 2
                height: 6
                color: SettingsLook.line
            }

            StyledText {
                Accessible.ignored: true
                x: hour.index === 0 ? -root.thumb / 2 : hour.index === 4 ? root.thumb / 2 - width : -width / 2
                y: 9
                text: SettingsState.minuteText(hour.minutes)
                color: Appearance.colour.textDim
            }
        }
    }

    SquircleRect {
        x: root.xOf(clock.hours * 60 + clock.minutes) - width / 2
        y: line.y - 6
        width: 3
        height: line.height + 12
        pill: "place"
        color: Appearance.colour.text
    }

    component Handle: Item {
        id: handle

        property var row: ({})
        property int minutes: 0
        property string icon: ""

        signal wanted(int at)

        readonly property bool keyable: root.on
        readonly property string adjusts: "horizontal"
        readonly property bool flashing: !!SettingsView.flash && SettingsView.flash.uid === handle.row.uid

        function adjust(steps: int): void {
            handle.wanted(handle.minutes + steps * Night.STEP);
        }

        Accessible.role: Accessible.Slider
        Accessible.name: `${handle.row.label}, ${SettingsState.minuteText(handle.minutes)}`
        Accessible.focusable: handle.keyable
        Accessible.onIncreaseAction: if (root.on)
            handle.adjust(1)
        Accessible.onDecreaseAction: if (root.on)
            handle.adjust(-1)

        x: root.xOf(handle.minutes) - width / 2
        y: line.y
        width: root.thumb
        height: line.height

        FocusMark {
            shown: handle.activeFocus || handle.flashing
            pill: "object"
        }

        SquircleRect {
            anchors.fill: parent
            anchors.margins: 3
            pill: "object"
            color: root.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.fillStrong
            scale: grip.value

            Follow {
                id: grip

                target: grab.pressed ? 1.15 : grab.containsMouse ? 1.08 : 1
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Icon {
                anchors.centerIn: parent
                name: handle.icon
                fill: 1
                size: 14
                color: root.on ? Appearance.colour.chosen : Appearance.colour.textDim
            }
        }

        MouseArea {
            id: grab

            Accessible.ignored: true
            anchors.fill: parent
            anchors.margins: -6
            enabled: root.on
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: mouse => {
                if (grab.pressed)
                    handle.wanted(Night.minutesAt((grab.mapToItem(root, mouse.x, 0).x - root.thumb / 2) / root.travel));
            }
        }
    }
}
