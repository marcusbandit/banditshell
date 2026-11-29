pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

DeskWidget {
    id: root

    property bool running: true

    readonly property real pad: Appearance.padding.card

    function tint(state: string): color {
        if (state === "success")
            return Appearance.hue.ansi.green;
        if (state === "failure")
            return Appearance.colour.failed;
        if (state === "cancelled")
            return Appearance.colour.textFaint;
        return Appearance.colour.accent;
    }

    key: "actions"
    fallbackSize: "medium"
    situations: [
        {
            key: "idle",
            label: "Nothing running",
            fallback: "small"
        },
        {
            key: "busy",
            label: "Running",
            fallback: "medium"
        }
    ]
    situation: ActionRuns.rows.count > 0 ? "busy" : "idle"
    samples: ({
            idle: {
                rows: noRuns
            },
            busy: {
                rows: sampleRuns
            }
        })

    onRunningChanged: ActionRuns.watch(root, root.running)
    Component.onCompleted: ActionRuns.watch(root, root.running)
    Component.onDestruction: ActionRuns.watch(root, false)

    ListModel {
        id: noRuns
    }

    ListModel {
        id: sampleRuns

        ListElement {
            repo: "example-app"
            workflow: "Nightly"
            where: "main"
            state: "running"
            progress: 0.64
            remaining: 960
            job: "linux / build"
        }

        ListElement {
            repo: "example-site"
            workflow: "CI"
            where: "#42"
            state: "running"
            progress: 0.3
            remaining: 240
            job: "test"
        }

        ListElement {
            repo: "example-tool"
            workflow: "Release"
            where: "main"
            state: "queued"
            progress: 0
            remaining: -1
            job: ""
        }
    }

    small: Face {
        columns: 18
        shownRows: 1
    }

    medium: Face {
        columns: 22
        shownRows: 3
    }

    large: Face {
        columns: 26
        shownRows: 6
    }

    component Face: Item {
        id: face

        property int columns: 22
        property int shownRows: 3
        property var sample: null

        readonly property var feed: face.sample ?? ActionRuns
        readonly property bool empty: face.feed.rows.count === 0
        readonly property int extra: Math.max(0, face.feed.rows.count - face.shownRows)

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
                text: "Nothing running"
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

                delegate: Run {
                    width: list.width
                    visible: index < face.shownRows
                }
            }

            StyledText {
                width: parent.width
                visible: face.extra > 0
                text: `${face.extra} more`
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }
        }
    }

    component Run: Column {
        id: run

        required property int index
        required property string repo
        required property string workflow
        required property string where
        required property string state
        required property real progress
        required property real remaining
        required property string job

        readonly property bool waiting: run.state === "queued"
        readonly property color tone: root.tint(run.state)

        spacing: Appearance.padding.hair

        Item {
            width: parent.width
            height: runTitle.implicitHeight

            StyledText {
                id: runTitle

                width: runWhen.x - Appearance.padding.normal
                text: run.workflow
                color: run.waiting ? Appearance.colour.textDim : Appearance.colour.text
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            StyledText {
                id: runWhen

                anchors.right: parent.right
                anchors.baseline: runTitle.baseline
                text: ActionRuns.left({
                    state: run.state,
                    remaining: run.remaining
                })
                color: run.state === "running" || run.waiting ? Appearance.colour.textDim : run.tone
                font.pixelSize: Appearance.font.size.small
            }
        }

        StyledText {
            width: parent.width
            text: [run.repo, run.where, run.job].filter(s => s !== "").join("  ·  ")
            color: Appearance.colour.textFaint
            font.pixelSize: Appearance.font.size.small
            elide: Text.ElideRight
        }

        Gauge {
            width: parent.width
            implicitHeight: 4
            value: eased.value
            track: Appearance.colour.fill
            fill: run.waiting ? "transparent" : run.tone

            Follow {
                id: eased

                target: run.progress
                speed: Appearance.animation.revealSpeed
                epsilon: 0.001
                startsAtTarget: true
            }
        }
    }
}
