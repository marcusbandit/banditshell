import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.scenes

Item {
    id: root

    property alias scene: scene.scene
    property alias layout: scene.layout
    property alias options: scene.options
    property alias seen: scene.seen
    property alias passes: scene.passes
    property alias detailed: scene.detailed
    property alias menuWidth: scene.menuWidth
    property alias frame: scene.frame

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal - 4
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.ink, Appearance.light ? 0.12 : 0.5)
    }

    WindowScene {
        id: scene

        anchors.fill: parent
        anchors.margins: 6
        gap: 2
        mark: Math.max(14, height * 0.14)
        bend: Math.min(8, Appearance.rounding.small)
        pane: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.14)
        line: SettingsLook.line
        lineFront: Appearance.colour.text
    }
}
