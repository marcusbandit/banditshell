import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property string output

    readonly property bool bare: Hypr.windowsOn(root.output) === 0

    Connections {
        target: Wallpaper

        function onReplayRequested(screen: string): void {
            if (screen === root.output)
                view.replay();
        }
    }

    WallpaperView {
        id: view

        anchors.fill: parent
        opacity: shown.value

        output: root.output
        playing: Wallpaper.enabled && Config.values.wallpaper.animate && root.bare && !Appearance.lessMotion
        audible: Config.values.wallpaper.audio

        Follow {
            id: shown

            target: Wallpaper.enabled ? 1 : 0
            speed: Appearance.animation.settleSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }
}
