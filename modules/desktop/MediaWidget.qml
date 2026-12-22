pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.config
import qs.components
import qs.services
import qs.modules.media
import "../../components/squircle.js" as Squircle
import "media-face.js" as Face

DeskWidget {
    id: root

    property bool running: true
    property real progress: 0

    readonly property real pad: Appearance.padding.card
    readonly property bool idle: !Media.hasTrack

    property real artAspect: 0
    readonly property var player: ({
            bus: Media.active?.dbusName ?? "",
            entry: Media.active?.desktopEntry ?? "",
            identity: Media.active?.identity ?? "",
            url: Media.urlOf(Media.active),
            aspect: root.artAspect
        })
    readonly property string kind: Face.kindOf(root.player)

    readonly property int linesBefore: Number(root.chosen.before) || 0
    readonly property bool wantsLyrics: root.visible && root.running && !root.idle && root.kind === "music" && root.form === "medium" && root.chosen.lyrics !== false
    property bool holdingLyrics: false
    property bool hadLyrics: false
    readonly property var band: Face.band(Lyrics.lines)
    readonly property bool hasLyrics: Lyrics.synced && root.band.texts.length > 0
    readonly property bool lyricsRoom: root.wantsLyrics && (root.hasLyrics || Lyrics.loading && root.hadLyrics)
    readonly property real mediumHead: Math.max(root.cellsTall(5), root.pad * 2 + Appearance.font.line.normal + Appearance.font.line.small + 2 + Math.round(Appearance.font.iconSize * 1.8))
    readonly property real lyricReserve: Math.round(Appearance.font.size.normal * Appearance.font.leading) * 4 + Appearance.padding.hair * 4
    property int lyricIndex: -1
    property real lyricTime: 0

    function measure(): void {
        root.progress = Media.length > 0 ? Math.max(0, Math.min(1, Media.now() / Media.length)) : 0;
    }

    function follow(): void {
        root.lyricTime = Media.now();
        root.lyricIndex = root.wantsLyrics && root.hasLyrics ? Lyrics.indexAt(root.lyricTime) : -1;
    }

    function holdLyrics(want: bool): void {
        if (want === root.holdingLyrics)
            return;
        root.holdingLyrics = want;
        if (want)
            Lyrics.hold();
        else
            Lyrics.release();
    }

    onWantsLyricsChanged: {
        root.holdLyrics(root.wantsLyrics);
        root.follow();
    }
    onHasLyricsChanged: root.follow()
    Component.onCompleted: root.holdLyrics(root.wantsLyrics)
    Component.onDestruction: root.holdLyrics(false)

    key: "media"

    function inspectData(): var {
        return {
            available: Media.available,
            playing: Media.playing,
            hasTrack: Media.hasTrack,
            idle: root.idle,
            kind: root.kind,
            title: Media.title,
            artist: Media.artist,
            artists: Media.artists,
            album: Media.album,
            app: Media.app,
            source: Media.source,
            length: Media.length,
            position: Media.now(),
            progress: root.progress,
            artAspect: root.artAspect,
            wantsLyrics: root.wantsLyrics,
            hasLyrics: root.hasLyrics,
            lyricIndex: root.lyricIndex,
            lyricsCount: root.band.texts.length,
            currentLyric: root.lyricIndex >= 0 && root.lyricIndex < root.band.texts.length ? root.band.texts[root.lyricIndex] : ""
        };
    }
    fallbackSize: "small"
    sizesItself: true
    resizableForms: ["medium"]
    fills: root.form === "medium" && !root.reach && root.lyricsRoom
    fillFloor: root.cellsTall(Math.ceil((root.mediumHead + root.lyricReserve + root.pad + root.grid.gap) / root.grid.py))
    options: [
        {
            kind: "toggle",
            key: "lyrics",
            label: "Synced lyrics",
            value: true
        },
        {
            kind: "choice",
            key: "before",
            label: "Sung lines kept above",
            value: "0",
            choices: [
                {
                    value: "0",
                    label: "None"
                },
                {
                    value: "1",
                    label: "1"
                },
                {
                    value: "2",
                    label: "2"
                },
                {
                    value: "3",
                    label: "3"
                }
            ]
        },
        {
            kind: "toggle",
            key: "progress",
            label: "Progress bar",
            value: true
        }
    ]
    minSpan: ({
            cols: 10,
            rows: Math.ceil((root.mediumHead + root.grid.gap) / root.grid.py - 1e-6)
        })
    situations: [
        {
            key: "playing",
            label: "Playing",
            fallback: ""
        },
        {
            key: "idle",
            label: "Nothing playing",
            fallback: "hidden",
            hides: true
        }
    ]
    situation: root.idle ? "idle" : "playing"
    samples: ({
            playing: {
                hasTrack: true,
                playing: true,
                title: "Example Song",
                artist: "Alex Example",
                app: "Example Player",
                artUrl: "",
                cover: true,
                length: 213,
                at: 0.38
            },
            idle: {
                hasTrack: false,
                playing: false,
                title: "",
                artist: "",
                app: "",
                artUrl: "",
                cover: false,
                length: 0,
                at: 0
            }
        })

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.running && root.visible && !root.idle && root.form !== "large"
        onTriggered: root.measure()
    }

    FrameAnimation {
        running: root.wantsLyrics && root.hasLyrics && Media.playing && !root.dragging
        onTriggered: root.follow()
    }

    Connections {
        target: Lyrics

        function onStateChanged(): void {
            if (!Lyrics.loading)
                root.hadLyrics = root.hasLyrics;
        }

        function onLinesChanged(): void {
            root.follow();
        }
    }

    Image {
        id: probe

        visible: false
        asynchronous: true
        source: !root.idle && Face.needsArt(root.player) ? Media.artUrl : ""
        sourceSize.width: 64
        sourceSize.height: 64
        onStatusChanged: if (probe.status === Image.Ready && probe.implicitHeight > 0)
            root.artAspect = probe.implicitWidth / probe.implicitHeight
        onSourceChanged: if (probe.source.toString() === "")
            root.artAspect = 0
    }

    Connections {
        target: Media

        function onPositionChanged(): void {
            root.measure();
            root.follow();
        }

        function onLengthChanged(): void {
            root.measure();
        }
    }

    small: Item {
        id: smallFace

        property var sample: null
        readonly property var feed: smallFace.sample ?? Media
        readonly property bool idle: !smallFace.feed.hasTrack

        implicitWidth: root.restWide(Math.round(Appearance.font.size.small * 18) + root.pad * 2)
        implicitHeight: smallArt.height + Appearance.padding.normal * 2

        Art {
            id: smallArt

            feed: smallFace.feed
            x: Appearance.padding.normal
            y: Appearance.padding.normal
            size: Math.round(Appearance.font.size.small * 2.6)
            corner: Appearance.rounding.small
        }

        Column {
            x: smallArt.x + smallArt.width + Appearance.padding.normal
            width: smallPlay.x - x - Appearance.padding.small
            anchors.verticalCenter: smallArt.verticalCenter

            StyledText {
                width: parent.width
                text: smallFace.idle ? "Nothing playing" : smallFace.feed.title
                font.weight: Font.DemiBold
                color: smallFace.idle ? Appearance.colour.textDim : Appearance.colour.text
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                visible: text !== ""
                text: smallFace.idle ? "" : smallFace.feed.artists ?? smallFace.feed.artist
                color: Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }
        }

        Press {
            id: smallPlay

            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.normal
            anchors.verticalCenter: smallArt.verticalCenter
            visible: !smallFace.idle
            icon: smallFace.feed.playing ? "pause" : "play_arrow"
            Accessible.name: smallFace.feed.playing ? "Pause" : "Play"
            onClicked: Media.toggle()
        }
    }

    medium: Item {
        id: mediumFace

        property var sample: null
        readonly property var feed: mediumFace.sample ?? Media
        readonly property bool idle: !mediumFace.feed.hasTrack
        readonly property bool video: !mediumFace.idle && (mediumFace.sample ? mediumFace.sample.kind === "video" : root.kind === "video")
        readonly property bool carried: !mediumFace.sample && root.dragging
        readonly property var reach: mediumFace.sample ? null : root.reach
        readonly property bool sung: !mediumFace.sample && !mediumFace.video && !mediumFace.carried && root.lyricsRoom && (!mediumFace.reach || mediumFace.stretch >= lyricBand.reserve / 4)
        readonly property real progress: mediumFace.sample ? mediumFace.sample.at : root.progress
        readonly property real wordsHeight: Appearance.font.line.normal + Appearance.font.line.small + 2
        readonly property real head: root.mediumHead
        readonly property real artHeight: mediumFace.head - root.pad * 2
        readonly property int fillCells: Math.floor((root.room + root.grid.gap) / root.grid.py + 1e-6)
        readonly property real stretch: mediumFace.reach ? Math.max(0, root.cellsTall(mediumFace.reach.rows) - mediumFace.head - root.pad - root.grid.gap) : Math.max(lyricBand.reserve, root.cellsTall(mediumFace.fillCells) - mediumFace.head - root.pad - root.grid.gap)
        readonly property real below: mediumFace.sung ? mediumFace.stretch : mediumFace.video ? videoTitle.implicitHeight : 0
        readonly property real belowY: mediumFace.head + Math.round((mediumFace.height - mediumFace.head - root.pad - mediumFace.below) / 2)

        implicitWidth: root.cellsWide(mediumFace.reach ? Math.max(root.minSpan.cols, mediumFace.reach.cols) : root.defaultCells)
        implicitHeight: mediumFace.carried ? mediumFace.head : mediumFace.reach ? Math.max(mediumFace.head, root.cellsTall(mediumFace.reach.rows)) : mediumFace.below > 0 ? root.cellsTall(Math.ceil((mediumFace.head + mediumFace.below + root.pad + root.grid.gap) / root.grid.py)) : mediumFace.head

        Art {
            id: mediumArt

            feed: mediumFace.feed
            x: root.pad
            y: root.pad
            size: mediumFace.artHeight
            across: mediumFace.video ? Math.round(mediumFace.artHeight * Face.thumbAspect(mediumFace.sample ? mediumFace.sample.aspect : root.artAspect)) : mediumFace.artHeight
            glyph: mediumFace.video ? "movie" : "music_note"
        }

        Column {
            x: mediumArt.x + mediumArt.width + root.pad
            width: parent.width - x - root.pad
            y: mediumFace.idle ? mediumArt.y + (mediumArt.height - height) / 2 : root.pad
            spacing: 2

            Words {
                width: parent.width
                visible: !mediumFace.video
                feed: mediumFace.feed
                lines: 1
            }

            StyledText {
                width: parent.width
                visible: mediumFace.video
                text: mediumFace.feed.artist || mediumFace.feed.app
                color: Appearance.colour.text
                font.pixelSize: Appearance.font.size.normal
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                visible: mediumFace.video && text !== ""
                text: mediumFace.sample ? mediumFace.feed.app : Media.source
                color: Appearance.colour.textDim
                elide: Text.ElideRight
            }
        }

        StyledText {
            id: videoTitle

            x: root.pad
            y: mediumFace.belowY
            width: parent.width - root.pad * 2
            visible: mediumFace.video
            text: mediumFace.feed.title
            color: Appearance.colour.text
            font.pixelSize: Appearance.font.size.normal
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        Controls {
            id: mediumControls

            visible: !mediumFace.idle
            feed: mediumFace.feed
            x: mediumArt.x + mediumArt.width + root.pad - Appearance.padding.small
            readonly property real glyph: Math.round(Appearance.font.iconSize * 1.05)

            y: Math.max(root.pad + mediumFace.wordsHeight, mediumArt.y + mediumArt.height - height + Math.round((height - glyph) / 2 + glyph * 0.22))
        }

        Item {
            Accessible.role: Accessible.Graphic
            Accessible.name: `${Math.round(mediumFace.progress * 100)}% played`

            x: mediumControls.x + mediumControls.width + Appearance.padding.normal
            width: parent.width - x - root.pad
            height: 3
            anchors.verticalCenter: mediumControls.verticalCenter
            visible: !mediumFace.idle && mediumFace.feed.length > 0 && width > height * 4 && root.chosen.progress !== false

            SquircleRect {
                anchors.fill: parent
                pill: "object"
                color: Appearance.colour.fillStrong
            }

            SquircleRect {
                width: Math.max(parent.height, parent.width * mediumFace.progress)
                height: parent.height
                pill: "object"
                color: Appearance.colour.text
            }
        }

        Item {
            id: lyricBand

            readonly property int focal: Math.max(0, root.lyricIndex)
            readonly property int topIndex: {
                let at = lyricBand.focal;
                let left = root.linesBefore;
                while (left > 0 && at > 0) {
                    at -= 1;
                    if (!Lyrics.lines[at]?.gap)
                        left -= 1;
                }
                return at;
            }
            readonly property Item focusItem: lyricRows.count > 0 ? lyricRows.itemAt(Math.min(lyricBand.topIndex, lyricRows.count - 1)) : null
            readonly property real reserve: root.lyricReserve
            readonly property real fade: Appearance.padding.large
            readonly property real edge: lyricBand.browsing ? lyricBand.fade : 0
            readonly property real maxScroll: Math.max(0, lyricColumn.height - lyricBand.height + lyricBand.fade)
            property bool browsing: false
            property real browseTarget: 0

            x: root.pad - Appearance.padding.normal
            y: mediumFace.head + Math.max(0, Math.round((mediumFace.height - mediumFace.head - root.pad - mediumFace.stretch) / 2))
            width: parent.width - x * 2
            height: mediumFace.stretch
            opacity: lyricFade.value
            visible: lyricFade.value > 0.002

            Follow {
                id: lyricFade

                target: mediumFace.sung ? 1 : 0
                speed: mediumFace.sung ? Appearance.animation.settleSpeed * 0.7 : Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Follow {
                id: lyricScroll

                target: lyricBand.browsing ? lyricBand.browseTarget : lyricBand.focusItem ? lyricBand.focusItem.y : 0
                speed: lyricBand.browsing ? Appearance.animation.scrollSpeed : Appearance.animation.scrollSpeed * 0.55
                epsilon: 0.2
                startsAtTarget: true
            }

            Timer {
                id: lyricComeBack

                interval: 3500

                onTriggered: lyricBand.browsing = false
            }

            Connections {
                target: root

                function onBandChanged(): void {
                    lyricBand.browsing = false;
                    Qt.callLater(lyricScroll.snap);
                }
            }

            Item {
                anchors.fill: parent
                clip: true

                layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: lyricEdges
                    maskThresholdMin: 0.0
                    maskSpreadAtMin: 1.0
                }

                Column {
                    id: lyricColumn

                    width: parent.width
                    y: -lyricScroll.value

                    Repeater {
                        id: lyricRows

                        model: root.lyricsRoom && root.hasLyrics ? Lyrics.lines : []

                        delegate: LyricLine {
                            id: lyricRow

                            readonly property bool gap: !!lyricRow.modelData.gap
                            readonly property bool near: lyricRow.index >= lyricBand.topIndex - 1 && lyricRow.index <= lyricBand.focal + 3

                            current: root.lyricIndex
                            time: lyricRow.near ? root.lyricTime : -1
                        }
                    }

                    Item {
                        width: parent.width
                        height: lyricCredit.implicitHeight + Appearance.padding.huge
                        visible: lyricRows.count > 0

                        StyledText {
                            id: lyricCredit

                            x: Appearance.padding.normal
                            anchors.bottom: parent.bottom
                            width: parent.width - Appearance.padding.normal * 2
                            wrapMode: Text.Wrap
                            text: Lyrics.credit
                            color: Appearance.colour.textFaint
                        }
                    }
                }
            }

            Item {
                id: lyricEdges

                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    width: parent.width
                    height: lyricBand.edge
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "transparent"
                        }
                        GradientStop {
                            position: 1
                            color: "white"
                        }
                    }
                }

                Rectangle {
                    y: lyricBand.edge
                    width: parent.width
                    height: Math.max(0, parent.height - y - lyricBand.edge)
                    color: "white"
                }

                Rectangle {
                    y: parent.height - lyricBand.edge
                    width: parent.width
                    height: lyricBand.edge
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "white"
                        }
                        GradientStop {
                            position: 1
                            color: "transparent"
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

                onWheel: event => {
                    if (event.phase === Qt.ScrollBegin || event.phase === Qt.ScrollEnd) {
                        event.accepted = false;
                        return;
                    }
                    if (Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) || Math.abs(event.pixelDelta.x) > Math.abs(event.pixelDelta.y) || event.angleDelta.y === 0 && event.pixelDelta.y === 0) {
                        event.accepted = false;
                        return;
                    }
                    if (!lyricBand.browsing) {
                        lyricBand.browsing = true;
                        lyricBand.browseTarget = lyricScroll.value;
                    }
                    if (event.phase === Qt.NoScrollPhase) {
                        const notches = event.angleDelta.y !== 0 ? event.angleDelta.y / 120 : event.pixelDelta.y / 15;
                        lyricBand.browseTarget = Math.max(0, Math.min(lyricBand.maxScroll, lyricBand.browseTarget - notches * ControlTuning.wheelNotch));
                    } else {
                        lyricBand.browseTarget = Math.max(0, Math.min(lyricBand.maxScroll, lyricScroll.value - event.pixelDelta.y));
                        lyricScroll.snap();
                    }
                    lyricComeBack.restart();
                }
            }
        }
    }

    large: Item {
        id: largeFace

        property var sample: null
        readonly property var feed: largeFace.sample ?? Media
        readonly property bool idle: !largeFace.feed.hasTrack

        implicitWidth: Math.round(Appearance.font.size.small * 20) + root.pad * 2
        implicitHeight: body.implicitHeight + root.pad * 2

        Column {
            id: body

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.large

            Art {
                Accessible.role: Accessible.Button
                Accessible.name: "Open media"
                Accessible.ignored: largeFace.idle
                Accessible.onPressAction: if (enabled && !largeFace.idle)
                    Panels.open("media", {})

                feed: largeFace.feed
                size: parent.width
                corner: Appearance.rounding.large

                MouseArea {
                    anchors.fill: parent
                    enabled: !largeFace.idle
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Panels.open("media", {})
                }
            }

            Column {
                width: parent.width
                spacing: 2

                Words {
                    width: parent.width
                    feed: largeFace.feed
                    lines: 2
                }

                StyledText {
                    width: parent.width
                    visible: text !== ""
                    text: largeFace.idle ? "" : largeFace.feed.app
                    color: Appearance.colour.textFaint
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }
            }

            Scrubber {
                width: parent.width
                visible: !largeFace.idle && largeFace.feed.length > 0
                sample: largeFace.sample
                watched: !largeFace.sample && root.running && root.form === "large"
                perPixel: true
            }

            Controls {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !largeFace.idle
                feed: largeFace.feed
                big: true
            }
        }
    }

    component Art: Item {
        id: art

        property var feed: Media
        property real size: 64
        property real across: art.size
        property real corner: Appearance.rounding.normal
        property string glyph: "music_note"

        width: art.across
        height: art.size

        SquircleRect {
            anchors.fill: parent
            radius: art.corner
            color: Appearance.colour.fill
        }

        Icon {
            anchors.centerIn: parent
            visible: !cover.ready && !art.feed.cover
            name: art.glyph
            size: Math.round(art.size * 0.4)
            color: Appearance.colour.textFaint
        }

        SquircleImage {
            id: cover

            anchors.fill: parent
            source: art.feed.hasTrack ? art.feed.artUrl : ""
            radius: art.corner
        }

        Shape {
            anchors.fill: parent
            visible: !!art.feed.cover
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"

                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: art.across
                    y2: art.size

                    GradientStop {
                        position: 0
                        color: Appearance.colour.accent
                    }

                    GradientStop {
                        position: 1
                        color: Appearance.colour.providerClaude
                    }
                }

                PathSvg {
                    path: Squircle.path(art.across, art.size, art.corner, art.corner, art.corner, art.corner, Appearance.rounding.power)
                }
            }
        }
    }

    component Words: Column {
        id: words

        property var feed: Media
        property int lines: 1

        readonly property bool idle: !words.feed.hasTrack

        spacing: 2

        StyledText {
            width: parent.width
            text: words.idle ? "Nothing playing" : words.feed.title
            color: words.idle ? Appearance.colour.textDim : Appearance.colour.text
            font.pixelSize: Appearance.font.size.normal
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            maximumLineCount: words.lines
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: words.idle ? "" : words.feed.artists ?? words.feed.artist
            color: Appearance.colour.textDim
            elide: Text.ElideRight
        }
    }

    component Controls: Row {
        id: controls

        property var feed: Media
        property bool big: false

        spacing: controls.big ? Appearance.padding.large : 0

        Press {
            icon: "skip_previous"
            Accessible.name: "Previous track"
            big: controls.big
            onClicked: Media.previous()
        }

        Press {
            icon: controls.feed.playing ? "pause" : "play_arrow"
            Accessible.name: controls.feed.playing ? "Pause" : "Play"
            big: controls.big
            main: true
            onClicked: Media.toggle()
        }

        Press {
            icon: "skip_next"
            Accessible.name: "Next track"
            big: controls.big
            onClicked: Media.next()
        }
    }

    component Press: Item {
        id: press

        property string icon: ""
        property bool big: false
        property bool main: false

        signal clicked

        Accessible.role: Accessible.Button
        Accessible.onPressAction: if (press.enabled && press.visible)
            press.clicked()

        width: Math.round(Appearance.font.iconSize * (press.big ? (press.main ? 2.6 : 2.1) : 1.8))
        height: press.width

        SquircleRect {
            anchors.fill: parent
            pill: "object"
            color: Appearance.colour.fill
            opacity: pressHover.hovered ? 1 : 0
        }

        Icon {
            anchors.centerIn: parent
            name: press.icon
            size: Math.round(Appearance.font.iconSize * (press.big ? (press.main ? 1.6 : 1.25) : 1.05))
            fill: 1
            color: press.main ? Appearance.colour.text : Appearance.colour.textDim
        }

        HoverHandler {
            id: pressHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: press.clicked()
        }
    }
}
