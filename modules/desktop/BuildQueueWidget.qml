pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

DeskWidget {
    id: root

    readonly property real pad: Appearance.padding.card

    key: "builds"

    function inspectData(): var {
        const list = [];
        for (let i = 0; i < BuildQueue.rows.count; i++) {
            const r = BuildQueue.rows.get(i);
            list.push({
                building: r.building,
                title: r.title,
                thread: r.thread,
                project: r.project,
                repo: r.repo,
                slug: r.slug,
                progress: r.progress,
                elapsed: r.elapsed,
                remaining: r.remaining,
                guessed: r.guessed
            });
        }
        return {
            ready: BuildQueue.ready,
            url: BuildQueue.url,
            host: BuildQueue.host,
            building: BuildQueue.building,
            waiting: BuildQueue.waiting,
            emptyIn: BuildQueue.emptyIn,
            rows: list
        };
    }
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
                emptyIn: 0
            },
            busy: {
                rows: sampleJobs,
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
            thread: "Smoother list scrolling"
            project: "Example App"
            icon: ""
            glyph: ""
            tint: "cyan"
            repo: "example-app"
            slug: "example-app"
            progress: 0.62
            elapsed: 230
            remaining: 140
            guessed: false
        }

        ListElement {
            building: true
            title: "fix/40-crash-on-rotate"
            thread: "Crash when the screen rotates"
            project: "Example Phone"
            icon: ""
            glyph: ""
            tint: "green"
            repo: "example-phone"
            slug: "example-phone"
            progress: 0.18
            elapsed: 90
            remaining: 410
            guessed: true
        }

        ListElement {
            building: false
            title: "test/7-parser"
            thread: "Parser edge cases"
            project: "Example Tool"
            icon: ""
            glyph: ""
            tint: "magenta"
            repo: "example-tool"
            slug: "example-tool"
            progress: 0
            elapsed: 60
            remaining: 600
            guessed: false
        }

        ListElement {
            building: false
            title: "docs/21-readme"
            thread: "Rewrite the readme"
            project: "Example App"
            icon: ""
            glyph: ""
            tint: "cyan"
            repo: "example-app"
            slug: "example-app"
            progress: 0
            elapsed: 30
            remaining: 1500
            guessed: false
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
        shownRows: 6
    }

    component Glance: Item {
        id: glance

        property int columns: 22
        property int shownRows: 3
        property var sample: null

        readonly property var feed: glance.sample ?? BuildQueue
        readonly property int total: glance.feed.rows.count
        property int lead: 0
        readonly property int waiting: glance.total - glance.lead
        readonly property int hiddenBuilds: Math.max(0, glance.lead - glance.shownRows)
        readonly property real markSide: probe.implicitHeight + Appearance.padding.small + 4
        readonly property int fits: Math.max(1, Math.floor((queue.width - Math.max(drain.implicitWidth, reserve.implicitWidth) - Appearance.padding.normal + Appearance.padding.hair) / (glance.markSide + Appearance.padding.hair)))
        readonly property int marks: glance.waiting > glance.fits ? glance.fits - 1 : glance.waiting

        function recount(): void {
            let n = 0;
            for (let i = 0; i < glance.feed.rows.count; i++)
                if (glance.feed.rows.get(i).building)
                    n++;
            glance.lead = n;
        }

        implicitWidth: Math.round(Appearance.font.size.small * glance.columns) + root.pad * 2
        implicitHeight: (glance.total === 0 ? quiet.implicitHeight : stack.implicitHeight) + root.pad * 2

        onFeedChanged: glance.recount()
        Component.onCompleted: glance.recount()

        Connections {
            target: glance.feed.rows

            function onCountChanged(): void {
                glance.recount();
            }

            function onDataChanged(): void {
                glance.recount();
            }

            function onRowsMoved(): void {
                glance.recount();
            }
        }

        StyledText {
            id: reserve

            visible: false
            text: BuildQueue.drained(3540)
            font.pixelSize: Appearance.font.size.small
        }

        StyledText {
            id: probe

            visible: false
            text: "A"
            font.weight: Font.DemiBold
        }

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
                text: "Queue empty"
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

                delegate: Building {
                    width: stack.width
                    visible: building && index < glance.shownRows
                }
            }

            Item {
                id: queue

                width: stack.width
                height: glance.markSide
                visible: glance.waiting > 0 || glance.hiddenBuilds > 0

                Row {
                    spacing: Appearance.padding.hair

                    Repeater {
                        model: glance.feed.rows

                        delegate: Mark {
                            id: next

                            required property int index
                            required property bool building
                            required property string title
                            required property string thread
                            required property string project
                            required property string repo
                            required property string slug
                            required icon
                            required glyph
                            required tint

                            readonly property var facts: ({
                                    title: next.title,
                                    thread: next.thread,
                                    project: next.project,
                                    repo: next.repo,
                                    slug: next.slug
                                })

                            Accessible.role: Accessible.Graphic
                            Accessible.name: `${BuildQueue.project(next.facts)} waiting`

                            width: glance.markSide
                            height: glance.markSide
                            visible: !next.building && next.index - glance.lead < glance.marks
                            opacity: 0.75
                            letter: BuildQueue.initial(next.facts)
                        }
                    }

                    SquircleRect {
                        width: glance.markSide
                        height: glance.markSide
                        visible: glance.hiddenBuilds + glance.waiting > glance.marks
                        radius: width * 0.3
                        color: Appearance.colour.fill

                        StyledText {
                            anchors.centerIn: parent
                            text: `+${glance.hiddenBuilds + glance.waiting - glance.marks}`
                            Accessible.name: `${glance.hiddenBuilds + glance.waiting - glance.marks} more`
                            color: Appearance.colour.textDim
                            font.pixelSize: Appearance.font.size.small
                        }
                    }
                }

                StyledText {
                    id: drain

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: BuildQueue.drained(glance.feed.emptyIn)
                    color: Appearance.colour.textDim
                    font.pixelSize: Appearance.font.size.small
                }
            }
        }
    }

    component Building: Item {
        id: line

        required property int index
        required property bool building
        required property string title
        required property string thread
        required property string project
        required property string icon
        required property string glyph
        required property string tint
        required property string repo
        required property string slug
        required property real progress
        required property real remaining
        required property bool guessed

        readonly property var facts: ({
                building: line.building,
                title: line.title,
                thread: line.thread,
                project: line.project,
                repo: line.repo,
                slug: line.slug,
                remaining: line.remaining
            })
        readonly property real side: lineName.implicitHeight + Appearance.padding.small + 4

        implicitHeight: line.side

        Mark {
            width: line.side
            height: line.side
            icon: line.icon
            glyph: line.glyph
            tint: line.tint
            letter: BuildQueue.initial(line.facts)
        }

        StyledText {
            id: lineName

            x: line.side + Appearance.padding.normal
            width: lineWhen.x - x - Appearance.padding.normal
            text: BuildQueue.project(line.facts)
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        StyledText {
            id: lineWhen

            anchors.right: parent.right
            anchors.baseline: lineName.baseline
            text: BuildQueue.left(line.facts)
        }

        Gauge {
            Accessible.role: Accessible.Graphic
            Accessible.name: `${Math.round(line.progress * 100)}% built`

            x: lineName.x
            y: line.side - height
            width: parent.width - x
            implicitHeight: 4
            value: lineFill.value
            track: Appearance.colour.fill
            fill: line.guessed ? Qt.alpha(Appearance.colour.accent, 0.55) : Appearance.colour.accent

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
        property var sample: null

        readonly property var feed: face.sample ?? BuildQueue
        readonly property bool empty: face.feed.rows.count === 0
        readonly property real gap: Appearance.padding.card
        readonly property bool draining: !face.empty && face.feed.emptyIn > 0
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
        implicitHeight: (face.empty ? emptyTile.implicitHeight : face.viewHeight + (face.draining ? drainTile.implicitHeight + face.gap : 0)) + root.pad * 2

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

                    delegate: Job {
                        width: list.width
                    }
                }
            }
        }

        Row {
            id: drainTile

            x: root.pad
            y: scroller.y + scroller.height + face.gap
            visible: face.draining
            spacing: Appearance.padding.normal

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "done_all"
                size: Appearance.icon.small
                color: Appearance.colour.textDim
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: BuildQueue.drained(face.feed.emptyIn)
                color: Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.small
            }
        }
    }

    component Mark: Item {
        id: mark

        property string icon
        property string glyph
        property string tint
        property string letter

        readonly property color hue: mark.tint !== "" ? (Appearance.hue.ansi[mark.tint] ?? Appearance.colour.textDim) : Appearance.colour.textDim
        readonly property bool pictured: mark.icon !== "" && picture.ready

        SquircleRect {
            anchors.fill: parent
            visible: !mark.pictured
            radius: mark.width * 0.3
            color: mark.tint !== "" ? Qt.alpha(mark.hue, 0.2) : Appearance.colour.fill

            StyledText {
                anchors.centerIn: parent
                text: mark.glyph !== "" ? mark.glyph : mark.letter
                Accessible.ignored: true
                color: mark.tint !== "" ? mark.hue : Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.normal
                font.weight: Font.DemiBold
            }
        }

        SquircleImage {
            id: picture

            anchors.fill: parent
            visible: mark.pictured
            radius: mark.width * 0.3
            fillMode: Image.PreserveAspectFit
            source: BuildQueue.fileUrl(mark.icon)
        }
    }

    component Job: Item {
        id: job

        required property bool building
        required property string title
        required property string thread
        required property string project
        required property string icon
        required property string glyph
        required property string tint
        required property string repo
        required property string slug
        required property real progress
        required property real elapsed
        required property real remaining
        required property bool guessed

        readonly property var facts: ({
                building: job.building,
                title: job.title,
                thread: job.thread,
                project: job.project,
                repo: job.repo,
                slug: job.slug,
                elapsed: job.elapsed,
                remaining: job.remaining
            })
        readonly property real headHeight: head.height
        readonly property real side: jobName.implicitHeight + jobMeta.implicitHeight + Appearance.padding.hair

        implicitHeight: Math.max(job.side, words.implicitHeight)

        Mark {
            width: job.side
            height: job.side
            opacity: job.building ? 1 : 0.6
            icon: job.icon
            glyph: job.glyph
            tint: job.tint
            letter: BuildQueue.initial(job.facts)
        }

        Column {
            id: words

            x: job.side + Appearance.padding.normal
            width: parent.width - x
            spacing: Appearance.padding.hair

            Item {
                id: head

                width: parent.width
                height: jobName.implicitHeight

                StyledText {
                    id: jobName

                    width: jobWhen.x - Appearance.padding.normal
                    text: BuildQueue.name(job.facts)
                    color: job.building ? Appearance.colour.text : Appearance.colour.textDim
                    font.weight: Font.DemiBold
                    font.pixelSize: Appearance.font.size.normal
                    elide: Text.ElideRight
                }

                StyledText {
                    id: jobWhen

                    anchors.right: parent.right
                    anchors.baseline: jobName.baseline
                    text: BuildQueue.left(job.facts)
                    color: job.building ? Appearance.colour.text : Appearance.colour.textDim
                    font.pixelSize: Appearance.font.size.small
                }
            }

            StyledText {
                id: jobMeta

                width: parent.width
                text: BuildQueue.meta(job.facts)
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }

            Gauge {
                Accessible.role: Accessible.Graphic
                Accessible.name: `${Math.round(job.progress * 100)}% built`

                width: parent.width
                implicitHeight: 4
                visible: job.building
                value: eased.value
                track: Appearance.colour.fill
                fill: job.guessed ? Qt.alpha(Appearance.colour.accent, 0.55) : Appearance.colour.accent

                Follow {
                    id: eased

                    target: job.progress
                    speed: Appearance.animation.revealSpeed
                    epsilon: 0.001
                    startsAtTarget: true
                }
            }
        }
    }
}
