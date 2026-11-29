pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

DeskWidget {
    id: root

    readonly property real pad: Appearance.padding.card

    key: "builds"
    fallbackSize: "medium"
    situations: [
        {
            key: "idle",
            label: "Queue empty",
            fallback: "small"
        },
        {
            key: "busy",
            label: "Building",
            fallback: "medium"
        }
    ]
    situation: BuildQueue.rows.count > 0 ? "busy" : "idle"
    samples: ({
            idle: {
                rows: noJobs,
                building: 0,
                waiting: 0,
                emptyIn: 0
            },
            busy: {
                rows: sampleJobs,
                building: 2,
                waiting: 4,
                emptyIn: 1500
            }
        })

    ListModel {
        id: noJobs
    }

    ListModel {
        id: sampleJobs

        ListElement {
            building: true
            title: "feat/12-tidy-scroll"
            pr: 12
            box: "Example box"
            progress: 0.62
            remaining: 140
            startsIn: 0
        }

        ListElement {
            building: true
            title: "fix/40-crash-on-rotate"
            pr: 40
            box: "Example box"
            progress: 0.18
            remaining: 410
            startsIn: 0
        }

        ListElement {
            building: false
            title: "test/7-parser"
            pr: 7
            box: ""
            progress: 0
            remaining: 0
            startsIn: 140
        }

        ListElement {
            building: false
            title: "chore/3-deps"
            pr: 3
            box: ""
            progress: 0
            remaining: 0
            startsIn: 380
        }

        ListElement {
            building: false
            title: "docs/21-readme"
            pr: 21
            box: ""
            progress: 0
            remaining: 0
            startsIn: 620
        }

        ListElement {
            building: false
            title: "feat/9-dark-mode"
            pr: 9
            box: ""
            progress: 0
            remaining: 0
            startsIn: 900
        }
    }

    small: Face {
        columns: 16
        waitingRows: 0
        buildingRows: 1
    }

    medium: Face {
        columns: 22
        waitingRows: 3
        buildingRows: 2
    }

    large: Face {
        columns: 26
        waitingRows: 8
        buildingRows: 4
        drain: true
    }

    component Face: Item {
        id: face

        property int columns: 22
        property int waitingRows: 3
        property int buildingRows: 2
        property bool drain: false
        property var sample: null

        readonly property var feed: face.sample ?? BuildQueue
        readonly property bool empty: face.feed.rows.count === 0
        readonly property int extra: Math.max(0, face.feed.waiting - face.waitingRows) + Math.max(0, face.feed.building - face.buildingRows)

        implicitWidth: Math.round(Appearance.font.size.small * face.columns) + root.pad * 2
        implicitHeight: (face.empty ? emptyTile.implicitHeight : list.implicitHeight) + root.pad * 2

        Row {
            id: emptyTile

            x: root.pad
            y: root.pad
            visible: face.empty
            spacing: Appearance.padding.normal

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "done_all"
                size: Appearance.icon.normal
                color: Appearance.colour.textDim
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Queue empty"
                font.weight: Font.DemiBold
            }
        }

        Column {
            id: list

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            visible: !face.empty
            spacing: Appearance.padding.normal

            Repeater {
                model: face.feed.rows

                delegate: Job {
                    width: list.width
                    visible: building ? index < face.buildingRows : index - face.feed.building < face.waitingRows
                }
            }

            StyledText {
                width: parent.width
                visible: face.extra > 0
                text: `${face.extra} more`
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }

            StyledText {
                width: parent.width
                visible: face.drain && face.feed.emptyIn > 0
                text: `Empty in ${BuildQueue.duration(face.feed.emptyIn)}`
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }
        }
    }

    component Job: Column {
        id: job

        required property int index
        required property bool building
        required property string title
        required property int pr
        required property string box
        required property real progress
        required property real remaining
        required property real startsIn

        spacing: Appearance.padding.hair

        Item {
            width: parent.width
            height: jobTitle.implicitHeight

            StyledText {
                id: jobTitle

                width: jobWhen.x - Appearance.padding.normal
                text: job.title
                color: job.building ? Appearance.colour.text : Appearance.colour.textDim
                font.weight: job.building ? Font.DemiBold : Font.Normal
                font.pixelSize: job.building ? Appearance.font.size.normal : Appearance.font.size.small
                elide: Text.ElideRight
            }

            StyledText {
                id: jobWhen

                anchors.right: parent.right
                anchors.baseline: jobTitle.baseline
                text: job.building ? (job.remaining > 0 ? `${BuildQueue.duration(job.remaining)} left` : "") : job.startsIn > 0 ? `in ${BuildQueue.duration(job.startsIn)}` : "next"
                color: job.building ? Appearance.colour.textDim : Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }
        }

        StyledText {
            width: parent.width
            visible: job.building && text !== ""
            text: [job.pr > 0 ? `#${job.pr}` : "", job.box].filter(s => s !== "").join("  ·  ")
            color: Appearance.colour.textFaint
            font.pixelSize: Appearance.font.size.small
            elide: Text.ElideRight
        }

        Item {
            width: parent.width
            height: 4
            visible: job.building

            SquircleRect {
                anchors.fill: parent
                pill: "object"
                color: Appearance.colour.fill
            }

            SquircleRect {
                width: job.progress > 0 ? Math.max(parent.height, parent.width * job.progress) : 0
                height: parent.height
                pill: "object"
                color: Qt.alpha(Appearance.colour.accent, 0.85)
            }
        }
    }
}
