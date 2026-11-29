pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.media
import "../../components/squircle.js" as Squircle

DeskWidget {
    id: root

    property bool running: true
    property real progress: 0

    readonly property real pad: Appearance.padding.card
    readonly property bool idle: !Media.hasTrack

    function measure(): void {
        root.progress = Media.length > 0 ? Math.max(0, Math.min(1, Media.now() / Media.length)) : 0;
    }

    key: "media"
    fallbackSize: "small"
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

    Connections {
        target: Media

        function onPositionChanged(): void {
            root.measure();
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

        implicitWidth: Math.round(Appearance.font.size.small * 18) + root.pad * 2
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
                text: smallFace.idle ? "" : smallFace.feed.artist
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
            onClicked: Media.toggle()
        }
    }

    medium: Item {
        id: mediumFace

        property var sample: null
        readonly property var feed: mediumFace.sample ?? Media
        readonly property bool idle: !mediumFace.feed.hasTrack
        readonly property real progress: mediumFace.sample ? mediumFace.sample.at : root.progress
        readonly property real wordsHeight: Appearance.font.line.normal + Appearance.font.line.small + 2

        implicitWidth: root.cellsWide(root.defaultCells)
        implicitHeight: Math.max(root.cellsTall(5), root.pad * 2 + wordsHeight + mediumControls.height)

        Art {
            id: mediumArt

            feed: mediumFace.feed
            x: root.pad
            y: root.pad
            size: parent.height - root.pad * 2
        }

        Column {
            x: mediumArt.x + mediumArt.width + root.pad
            width: parent.width - x - root.pad
            y: mediumFace.idle ? mediumArt.y + (mediumArt.height - height) / 2 : root.pad
            spacing: 2

            Words {
                width: parent.width
                feed: mediumFace.feed
                lines: 1
            }
        }

        Controls {
            id: mediumControls

            visible: !mediumFace.idle
            feed: mediumFace.feed
            x: mediumArt.x + mediumArt.width + root.pad - Appearance.padding.small
            readonly property real glyph: Math.round(Appearance.font.iconSize * 1.05)

            y: Math.max(root.pad + parent.wordsHeight, mediumArt.y + mediumArt.height - height + Math.round((height - glyph) / 2 + glyph * 0.22))
        }

        Item {
            x: mediumControls.x + mediumControls.width + Appearance.padding.normal
            width: parent.width - x - root.pad
            height: 3
            anchors.verticalCenter: mediumControls.verticalCenter
            visible: !mediumFace.idle && mediumFace.feed.length > 0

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
        property real corner: Appearance.rounding.normal

        width: art.size
        height: art.size

        SquircleRect {
            anchors.fill: parent
            radius: art.corner
            color: Appearance.colour.fill
        }

        Icon {
            anchors.centerIn: parent
            visible: !cover.ready && !art.feed.cover
            name: "music_note"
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
                    x2: art.size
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
                    path: Squircle.path(art.size, art.size, art.corner, art.corner, art.corner, art.corner, Appearance.rounding.power)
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
            text: words.idle ? "" : words.feed.artist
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
            big: controls.big
            onClicked: Media.previous()
        }

        Press {
            icon: controls.feed.playing ? "pause" : "play_arrow"
            big: controls.big
            main: true
            onClicked: Media.toggle()
        }

        Press {
            icon: "skip_next"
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
