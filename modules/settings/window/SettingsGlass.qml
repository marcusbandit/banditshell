import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property string screen: ""
    property size desk: Qt.size(root.width, root.height)
    property point at: Qt.point((root.desk.width - root.width) / 2, (root.desk.height - root.height) / 2)
    property real solid: Appearance.light ? 0.84 : 0.3

    clip: true

    GlassSource {
        id: picture

        width: Math.max(root.width, root.desk.width)
        height: Math.max(root.height, root.desk.height)
        source: Wallpaper.enabled ? Wallpaper.faceOf(Wallpaper.shownOn(root.screen)) : ""
        focusPoint: Wallpaper.focusOn(root.screen, Wallpaper.shownOn(root.screen))
    }

    Glass {
        anchors.fill: parent
        backdrop: picture
        origin: root.at
        radius: 0
        frosting: 1
        bezel: 0
        sheen: 0
        ceiling: Appearance.light ? 1 : 0.3
        saturation: 0.7
        solid: root.solid
    }
}
