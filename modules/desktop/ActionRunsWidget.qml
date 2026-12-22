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

    function inspectData(): var {
        const list = [];
        for (let i = 0; i < ActionRuns.rows.count; i++) {
            const r = ActionRuns.rows.get(i);
            list.push({
                repo: r.repo,
                workflow: r.workflow,
                where: r.where,
                state: r.state,
                progress: r.progress,
                remaining: r.remaining,
                job: r.job,
                title: r.title,
                change: r.change,
                lanes: ActionRuns.lanes(r.lanes),
                lines: ActionRuns.lanes(r.lines)
            });
        }
        return {
            ready: ActionRuns.ready,
            state: ActionRuns.state,
            active: ActionRuns.active,
            repos: ActionRuns.repos,
            rows: list
        };
    }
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
            title: "Faster seeking in long episodes"
            change: "#88"
            lanes: '[{"name":"gate","state":"done","progress":1,"step":"","at":5,"of":5,"left":-1},{"name":"android / apk","state":"done","progress":1,"step":"","at":15,"of":15,"left":-1},{"name":"windows / build","state":"running","progress":0.8,"step":"Bundle","at":21,"of":25,"left":240},{"name":"linux / build","state":"running","progress":0.64,"step":"Test the core","at":13,"of":30,"left":900},{"name":"publish","state":"waiting","progress":0,"step":"","at":0,"of":0,"left":-1}]'
            lines: '[{"name":"linux / build","state":"running","progress":0.64,"step":"Test the core","at":13,"of":30,"left":900},{"name":"windows / build","state":"running","progress":0.8,"step":"Bundle","at":21,"of":25,"left":240}]'
        }

        ListElement {
            repo: "example-site"
            workflow: "CI"
            where: "#42"
            state: "running"
            progress: 0.3
            remaining: 240
            job: "test"
            title: "Dark mode for the reader"
            change: ""
            lanes: '[{"name":"lint","state":"done","progress":1,"step":"","at":4,"of":4,"left":-1},{"name":"test","state":"running","progress":0.3,"step":"Unit tests","at":4,"of":8,"left":240}]'
            lines: '[{"name":"test","state":"running","progress":0.3,"step":"Unit tests","at":4,"of":8,"left":240}]'
        }

        ListElement {
            repo: "example-tool"
            workflow: "Release"
            where: "main"
            state: "queued"
            progress: 0
            remaining: -1
            job: ""
            title: ""
            change: ""
            lanes: "[]"
            lines: "[]"
        }
    }

    small: Glance {
        columns: 18
        shownRows: 1
    }

    medium: Glance {
        implicitWidth: root.restWide(Math.round(Appearance.font.size.small * 22) + root.pad * 2)
        shownRows: 3
    }

    large: Face {
        columns: 26
        shownRows: 4
        shownLines: 8
    }

    component Glance: Item {
        id: glance

        property int columns: 22
        property int shownRows: 3
        property var sample: null

        readonly property var feed: glance.sample ?? ActionRuns
        readonly property int total: glance.feed.rows.count
        readonly property int extra: Math.max(0, glance.total - glance.shownRows)
        property var picked: []

        function pick(): void {
            const rank = state => state === "running" ? 0 : state === "queued" ? 1 : 2;
            const order = [];
            for (let i = 0; i < glance.feed.rows.count; i++)
                order.push({
                    at: i,
                    rank: rank(glance.feed.rows.get(i).state)
                });
            order.sort((a, b) => a.rank - b.rank || a.at - b.at);
            glance.picked = order.slice(0, glance.shownRows).map(o => o.at);
        }

        onFeedChanged: glance.pick()
        onShownRowsChanged: glance.pick()
        Component.onCompleted: glance.pick()

        Connections {
            target: glance.feed.rows

            function onCountChanged(): void {
                glance.pick();
            }

            function onDataChanged(): void {
                glance.pick();
            }

            function onRowsMoved(): void {
                glance.pick();
            }
        }

        implicitWidth: Math.round(Appearance.font.size.small * glance.columns) + root.pad * 2
        implicitHeight: (glance.total === 0 ? quiet.implicitHeight : stack.implicitHeight) + root.pad * 2

        Row {
            id: quiet

            x: root.pad
            y: root.pad
            visible: glance.total === 0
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
            id: stack

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            visible: glance.total > 0
            spacing: Appearance.padding.card

            Repeater {
                model: glance.feed.rows

                delegate: Line {
                    width: stack.width
                    visible: glance.picked.indexOf(index) >= 0
                }
            }

            StyledText {
                visible: glance.extra > 0
                text: `+${glance.extra}`
                Accessible.name: `${glance.extra} more`
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }
        }
    }

    component Line: Column {
        id: line

        required property int index
        required property string repo
        required property string workflow
        required property string state
        required property real progress
        required property real remaining

        readonly property bool live: line.state === "running"
        readonly property bool waiting: line.state === "queued"

        spacing: Appearance.padding.small

        Item {
            width: parent.width
            height: lineName.implicitHeight

            StyledText {
                id: lineName

                width: Math.min(implicitWidth, lineWhen.x - Appearance.padding.normal)
                text: line.repo.split("/").pop()
                color: line.waiting ? Appearance.colour.textDim : Appearance.colour.text
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            StyledText {
                x: lineName.width + Appearance.padding.normal
                width: Math.max(0, lineWhen.x - x - Appearance.padding.normal)
                anchors.baseline: lineName.baseline
                text: line.workflow
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }

            StyledText {
                id: lineWhen

                anchors.right: parent.right
                anchors.baseline: lineName.baseline
                text: ActionRuns.left({
                    state: line.state,
                    remaining: line.remaining
                })
                color: line.live ? Appearance.colour.text : line.waiting ? Appearance.colour.textDim : root.tint(line.state)
            }
        }

        Gauge {
            Accessible.role: Accessible.Graphic
            Accessible.name: `${Math.round(line.progress * 100)}% done`

            width: parent.width
            implicitHeight: 4
            visible: line.live
            value: lineFill.value
            track: Appearance.colour.fill
            fill: Appearance.colour.accent

            Follow {
                id: lineFill

                target: line.progress
                speed: Appearance.animation.revealSpeed
                epsilon: 0.001
                startsAtTarget: true
            }
        }
    }

    component Face: Item {
        id: face

        property int columns: 22
        property int shownRows: 3
        property int shownLines: 3
        property var sample: null

        readonly property var feed: face.sample ?? ActionRuns
        readonly property bool empty: face.feed.rows.count === 0
        readonly property real gap: Appearance.padding.card
        readonly property real viewHeight: {
            if (rows.count <= face.shownRows || list.implicitHeight <= 0)
                return list.implicitHeight;
            let height = 0;
            for (let i = 0; i < face.shownRows; i++) {
                const item = rows.itemAt(i);
                height += item ? item.implicitHeight + face.gap : 0;
            }
            const next = rows.itemAt(face.shownRows);
            return height + Math.round((next ? next.headHeight : 0) * 0.6);
        }

        implicitWidth: Math.round(Appearance.font.size.small * face.columns) + root.pad * 2
        implicitHeight: (face.empty ? emptyTile.implicitHeight : face.viewHeight) + root.pad * 2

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

        Flickable {
            id: scroller

            readonly property real fade: Appearance.padding.huge

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            height: face.viewHeight
            visible: !face.empty
            contentWidth: width
            contentHeight: list.implicitHeight
            interactive: scroller.contentHeight > scroller.height + 0.5
            flickableDirection: Flickable.VerticalFlick
            acceptedButtons: Qt.NoButton
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            onContentXChanged: if (scroller.contentX !== 0)
                scroller.contentX = 0

            layer.enabled: scroller.interactive
            layer.effect: ShaderEffect {
                readonly property vector4d fades: Qt.vector4d(scroller.atYBeginning ? 0 : scroller.fade, scroller.atYEnd ? 0 : scroller.fade, height, 1)
                readonly property vector4d crop: Qt.vector4d(0, 0, 0, 0)

                fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
            }

            WheelStep {
                flick: scroller
            }

            Column {
                id: list

                width: scroller.width
                spacing: face.gap

                Repeater {
                    id: rows

                    model: face.feed.rows

                    delegate: Run {
                        width: list.width
                        shownLines: face.shownLines
                    }
                }
            }
        }
    }

    component Run: Column {
        id: run

        required property string repo
        required property string workflow
        required property string where
        required property string state
        required property real progress
        required property real remaining
        required property string job
        required property string title
        required property string change
        required property string lanes
        required property string lines

        property int shownLines: 3

        readonly property bool waiting: run.state === "queued"
        readonly property bool live: run.state === "running"
        readonly property color tone: root.tint(run.state)
        readonly property var parts: ActionRuns.lanes(run.lanes)
        readonly property var busy: ActionRuns.lanes(run.lines)
        readonly property bool staged: run.live && run.parts.length > 0
        readonly property real headHeight: head.height

        spacing: Appearance.padding.hair

        Item {
            id: head

            width: parent.width
            height: runTitle.implicitHeight

            StyledText {
                id: runTitle

                width: runWhen.x - Appearance.padding.normal
                text: run.workflow
                color: run.waiting ? Appearance.colour.textDim : Appearance.colour.text
                font.weight: Font.DemiBold
                font.pixelSize: run.staged ? Appearance.font.size.large : Appearance.font.size.normal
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
                color: run.live ? Appearance.colour.text : run.waiting ? Appearance.colour.textDim : run.tone
                font.pixelSize: Appearance.font.size.small
            }
        }

        StyledText {
            width: parent.width
            visible: run.live && run.title !== ""
            text: run.title
            color: Appearance.colour.text
            font.pixelSize: Appearance.font.size.small
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: [run.repo, run.where, run.change, run.live ? (run.staged && run.busy.length > 0 ? "" : run.job) : run.title].filter(s => s !== "").join("  ·  ")
            color: Appearance.colour.textFaint
            font.pixelSize: Appearance.font.size.small
            elide: Text.ElideRight
        }

        Gauge {
            Accessible.role: Accessible.Graphic
            Accessible.name: `${Math.round(run.progress * 100)}% done`

            width: parent.width
            implicitHeight: 4
            visible: !run.staged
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

        Item {
            width: parent.width
            height: Appearance.padding.hair
            visible: run.staged
        }

        Row {
            id: track

            readonly property real gap: Appearance.padding.hair

            width: parent.width
            height: Appearance.padding.small
            visible: run.staged
            spacing: track.gap

            Repeater {
                model: run.parts.length

                delegate: Item {
                    id: part

                    required property int index
                    readonly property var lane: run.parts[part.index] ?? ({})

                    Accessible.role: Accessible.Graphic
                    Accessible.name: `${part.lane.name ?? "Job"} ${part.lane.state ?? ""}`

                    width: (track.width - track.gap * (run.parts.length - 1)) / Math.max(1, run.parts.length)
                    height: track.height

                    SquircleRect {
                        anchors.fill: parent
                        pill: "place"
                        color: Appearance.colour.fill
                    }

                    SquircleRect {
                        width: partFill.value > 0 ? Math.max(Math.min(part.height, part.width), part.width * partFill.value) : 0
                        height: part.height
                        pill: "place"
                        color: part.lane.state === "done" ? root.tint("success") : part.lane.state === "failed" ? root.tint("failure") : part.lane.state === "cancelled" ? root.tint("cancelled") : Appearance.colour.accent
                    }

                    Follow {
                        id: partFill

                        target: part.lane.state === "waiting" ? 0 : Math.max(0, Math.min(1, Number(part.lane.progress) || 0))
                        speed: Appearance.animation.revealSpeed
                        epsilon: 0.001
                        startsAtTarget: true
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: Appearance.padding.hair
            visible: run.staged && run.busy.length > 0
        }

        Repeater {
            model: run.staged ? Math.min(run.busy.length, run.shownLines) : 0

            delegate: Item {
                id: line

                required property int index
                readonly property var lane: run.busy[line.index] ?? ({})

                width: run.width
                height: lineName.implicitHeight

                SquircleRect {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Appearance.padding.small
                    height: Appearance.padding.small
                    pill: "object"
                    color: Appearance.colour.accent
                }

                StyledText {
                    id: lineName

                    x: Appearance.padding.small + Appearance.padding.normal
                    width: Math.min(implicitWidth, (lineWhen.x - x) * 0.6)
                    text: line.lane.name ?? ""
                    color: Appearance.colour.text
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }

                StyledText {
                    x: lineName.x + lineName.width + Appearance.padding.normal
                    width: Math.max(0, lineWhen.x - x - Appearance.padding.normal)
                    anchors.baseline: lineName.baseline
                    visible: width >= Appearance.font.size.small * 6
                    text: line.lane.step ?? ""
                    color: Appearance.colour.textFaint
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }

                StyledText {
                    id: lineWhen

                    anchors.right: parent.right
                    anchors.baseline: lineName.baseline
                    text: ActionRuns.soon(line.lane)
                    color: Appearance.colour.textDim
                    font.pixelSize: Appearance.font.size.small
                }
            }
        }
    }
}
