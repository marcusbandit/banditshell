import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.wallpaper
import qs.services

MapBlock {
    id: root

    readonly property bool shows: SettingsState.v("wallOn")
    readonly property string path: root.shows ? Wallpaper.shownOn(root.map.screen) : ""
    readonly property string face: Wallpaper.faceOf(root.path)
    readonly property real stageWidth: 1280
    readonly property real stageHeight: root.stageWidth / root.map.aspect
    readonly property real cover: Math.max(root.map.across / root.stageWidth, root.map.down / root.stageHeight)

    part: "wallpaper"
    plain: true
    stays: true
    present: root.shows
    rest: Qt.rect(0, 0, root.map.across, root.map.down)

    Rectangle {
        anchors.fill: parent
        color: root.shows ? root.map.empty : "black"
    }

    Item {
        anchors.fill: parent
        clip: true
        visible: root.shows

        Item {
            anchors.centerIn: parent
            width: root.stageWidth
            height: root.stageHeight
            scale: root.cover

            CoverImage {
                source: root.face
                focusPoint: Wallpaper.focusOn(root.map.screen, root.path)
                sourceSize.width: root.stageWidth
                asynchronous: true
            }

            Loader {
                anchors.fill: parent
                active: root.focused && root.shows

                sourceComponent: WallpaperView {
                    id: view

                    output: root.map.screen
                    plain: true
                    playing: SettingsState.v("wallAnim") && !Appearance.lessMotion

                    readonly property var last: SettingsState.changes[0] ?? null
                    readonly property var display: Quickshell.screens.find(s => s.name === view.output) ?? null

                    sampled: view.display ? Qt.size(view.display.width * view.display.devicePixelRatio, view.display.height * view.display.devicePixelRatio) : Qt.size(0, 0)
                    onLastChanged: if (["wallTransition", "wallReveal"].includes(view.last?.k) && Date.now() - view.last.t < 1000)
                        again.restart()

                    Timer {
                        id: again

                        interval: 300
                        onTriggered: view.replay()
                    }

                    Connections {
                        target: Wallpaper

                        function onReplayRequested(screen: string): void {
                            if (screen === view.output)
                                view.replay();
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Appearance.colour.surfaceSolid, 0.4 * (1 - root.focal))
        }
    }

    SquircleRect {
        x: Math.min(root.map.labelX + (root.map.labelRoom - width) / 2, root.map.labelEnd - width)
        y: root.map.down - height - root.map.gap
        width: paper.width + root.map.gap * 2
        height: Math.max(30, root.map.unit * 8)
        radius: height * 0.3
        visible: !root.map.told && !root.away && !root.focused
        color: root.skin
        stroke: root.outline
        strokeWidth: root.outlineWidth

        MapLabel {
            id: paper

            anchors.centerIn: parent
            part: "wallpaper"
            named: root.map.named
            ink: root.ink
        }
    }
}
