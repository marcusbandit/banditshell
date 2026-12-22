pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.wallpaper
import qs.services

RoundFrame {
    id: root

    property bool pixels: false
    property bool wanted: false
    property string first: ""
    property string second: ""
    property real time: 900

    property int upper: 0
    property int played: 0
    property real seed: 0

    readonly property var screen: Quickshell.screens.find(s => s.name === Settings.screenName) ?? null
    readonly property Follow sweep: Follow {
        target: 1
        speed: 5000 / Math.max(1, root.time)
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
        onSettledChanged: if (settled)
            root.landed()
    }
    readonly property bool sweeping: !root.sweep.settled
    readonly property bool busy: root.sweeping || run.running

    function play(): void {
        if (!root.wanted || root.busy || !root.visible)
            return;
        root.played += 1;
        if (root.time <= 0 || Appearance.lessMotion) {
            root.upper = 1 - root.upper;
            root.landed();
            return;
        }
        if (root.pixels)
            return run.request("-");
        root.reveal();
    }

    function reveal(): void {
        root.seed = Math.random() * 6.283;
        run.release();
        root.sweep.value = 0;
        root.upper = 1 - root.upper;
    }

    function heard(): void {
        if (!run.settled)
            return;
        if (!run.loaded)
            return root.reveal();
        root.seed = Math.random() * 6.283;
        root.upper = 1 - root.upper;
        run.play();
    }

    function landed(): void {
        run.release();
        if (root.played < 4)
            again.restart();
    }

    function start(): void {
        root.played = 0;
        again.restart();
    }

    onWantedChanged: if (root.wanted)
        root.start()
    onTimeChanged: root.start()
    Component.onCompleted: if (root.wanted)
        root.start()

    Timer {
        id: again

        interval: 900
        onTriggered: root.play()
    }

    WallpaperTransitionRun {
        id: run

        plain: true
        screenWidth: root.screen ? Math.round(root.screen.width * root.screen.devicePixelRatio) : 1920
        screenHeight: root.screen ? Math.round(root.screen.height * root.screen.devicePixelRatio) : 1080
        onSettledChanged: if (run.settled)
            Qt.callLater(root.heard)
        onFinished: root.landed()
    }

    Repeater {
        id: sheets

        model: [root.first, root.second]

        delegate: Item {
            id: sheet

            required property string modelData
            required property int index

            readonly property bool above: sheet.index === root.upper

            anchors.fill: parent
            z: sheet.above ? 1 : 0
            clip: true
            layer.enabled: sheet.above && root.busy
            layer.effect: run.running ? pixelsEffect : revealEffect

            CoverImage {
                source: sheet.modelData
                sourceSize.width: 640
                asynchronous: true
            }

            Component {
                id: revealEffect

                RevealMask {
                    progress: root.sweep.value
                    aspect: root.width / Math.max(1, root.height)
                    seed: root.seed
                }
            }

            Component {
                id: pixelsEffect

                WallpaperTransition {
                    underItem: sheets.itemAt(1 - sheet.index)
                    field: run.field
                    line: run.line
                    t: run.t
                    outline: run.outline
                    ember: run.ember
                    seed: root.seed
                }
            }
        }
    }
}
