pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

DeskWidget {
    id: root

    property bool running: true

    readonly property real pad: Appearance.padding.card

    key: "reminders"

    function inspectData(): var {
        const list = [];
        for (let i = 0; i < Reminders.rows.count; i++) {
            const r = Reminders.rows.get(i);
            list.push({
                text: r.text,
                kind: r.kind,
                due: r.due,
                remaining: Reminders.countdown(r.due, Reminders.now)
            });
        }
        return {
            ready: Reminders.ready,
            state: Reminders.state,
            now: Reminders.now,
            rows: list
        };
    }
    fallbackSize: "medium"
    samples: ({
            "": {
                rows: sampleReminders,
                now: 0,
                countdown: due => ["04:12", "2:35", "9:05"][Math.round(due)] ?? "",
                clockOf: due => ["21:40", "Tomorrow 00:10", "Tomorrow 06:45"][Math.round(due)] ?? ""
            }
        })

    onRunningChanged: Reminders.watch(root, root.running)
    Component.onCompleted: Reminders.watch(root, root.running)
    Component.onDestruction: Reminders.watch(root, false)

    ListModel {
        id: sampleReminders

        ListElement {
            key: "1@0"
            text: "Take the bread out of the oven"
            kind: "remind"
            due: 0
        }

        ListElement {
            key: "2@1"
            text: "Call the dentist back"
            kind: "remind"
            due: 1
        }

        ListElement {
            key: "3@2"
            text: "Water the plants"
            kind: "remind"
            due: 2
        }
    }

    small: Face {
        columns: 18
        shownRows: 1
        textLines: 4
    }

    medium: Face {
        implicitWidth: root.restWide(Math.round(Appearance.font.size.small * 22) + root.pad * 2)
        shownRows: 3
        textLines: 4
    }

    large: Face {
        columns: 26
        shownRows: 6
        textLines: 8
    }

    component Face: Item {
        id: face

        property int columns: 22
        property int shownRows: 3
        property int textLines: 4
        property var sample: null

        readonly property var feed: face.sample ?? Reminders

        implicitWidth: Math.round(Appearance.font.size.small * face.columns) + root.pad * 2
        implicitHeight: list.implicitHeight + root.pad * 2

        Column {
            id: list

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.card

            Repeater {
                model: face.feed.rows

                delegate: Reminder {
                    feed: face.feed
                    textLines: face.textLines
                    width: list.width
                    visible: index < face.shownRows
                }
            }
        }
    }

    component Reminder: Item {
        id: reminder

        required property int index
        required property string text
        required property string kind
        required property real due

        property var feed: Reminders
        property int textLines: 4

        readonly property string remaining: reminder.feed.countdown(reminder.due, reminder.feed.now)
        readonly property bool ringing: reminder.remaining === "Due"

        implicitHeight: words.y + words.implicitHeight

        Icon {
            id: bell

            y: Math.round((clock.implicitHeight - height) / 2)
            name: reminder.kind === "task" ? "task_alt" : "alarm"
            size: Appearance.icon.normal
            color: reminder.ringing ? Appearance.colour.accent : Appearance.colour.textDim
        }

        StyledText {
            id: clock

            x: bell.width + Appearance.padding.normal
            text: reminder.remaining
            color: reminder.ringing ? Appearance.colour.accent : Appearance.colour.text
            font.weight: Font.DemiBold
            font.pixelSize: Appearance.font.size.large
            font.features: ({
                    tnum: 1
                })
        }

        StyledText {
            anchors.right: parent.right
            anchors.baseline: clock.baseline
            text: reminder.feed.clockOf(reminder.due, reminder.feed.now)
            color: Appearance.colour.textDim
            font.pixelSize: Appearance.font.size.small
        }

        StyledText {
            id: words

            y: clock.implicitHeight + Appearance.padding.hair
            width: parent.width
            text: reminder.text
            font.pixelSize: Appearance.font.size.small
            wrapMode: Text.Wrap
            maximumLineCount: reminder.textLines
            elide: Text.ElideRight
        }
    }
}
