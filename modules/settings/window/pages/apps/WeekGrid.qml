pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window

Item {
    id: root

    property int weeks: 2

    readonly property var now: new Date(SettingsState.tick)
    readonly property int numbered: TimeFormat.weekNumbers ? 1 : 0
    readonly property real cell: root.width / (7 + root.numbered)
    readonly property real line: root.height / (root.weeks + 1)

    function dayAt(week: int, column: int): date {
        const day = new Date(root.now);
        day.setHours(12, 0, 0, 0);
        day.setDate(day.getDate() - TimeFormat.weekdayLead(root.now) + week * 7 + column);
        return day;
    }

    component Cell: Item {
        id: cell

        property string text: ""
        property color ink: Appearance.colour.text
        property bool on: false

        width: root.cell
        height: root.line

        SquircleRect {
            anchors.centerIn: parent
            visible: cell.on
            height: Math.min(parent.height, parent.width)
            width: Math.min(parent.width, height * 1.4)
            radius: Appearance.rounding.small
            color: Appearance.colour.chosen
        }

        MapText {
            anchors.centerIn: parent
            room: cell.width * 0.8
            tall: cell.height * 0.86
            text: cell.text
            ink: cell.on ? SettingsLook.inkOn(Appearance.colour.chosen) : cell.ink
        }
    }

    Repeater {
        model: 7

        delegate: Cell {
            required property int index

            x: (index + root.numbered) * root.cell
            text: TimeFormat.weekdayInitial(TimeFormat.weekOrder[index])
            ink: Appearance.colour.textDim
        }
    }

    Repeater {
        model: TimeFormat.weekNumbers ? root.weeks : 0

        delegate: Cell {
            required property int index

            y: (index + 1) * root.line
            text: `${TimeFormat.weekNumber(root.dayAt(index, 0))}`
            ink: Appearance.colour.textFaint
        }
    }

    Repeater {
        model: root.weeks * 7

        delegate: Cell {
            required property int index

            readonly property int week: Math.floor(index / 7)
            readonly property date day: root.dayAt(week, index % 7)

            x: (index % 7 + root.numbered) * root.cell
            y: (week + 1) * root.line
            text: `${day.getDate()}`
            on: day.toDateString() === root.now.toDateString()
        }
    }
}
