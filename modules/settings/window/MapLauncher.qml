pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window.pages.launcher
import "pages/launcher/scenes.js" as Scenes
import "../catalogue.js" as Catalogue

MapBlock {
    id: root

    readonly property bool letters: SettingsState.v("concept") === "alphabet"
    readonly property real at: root.letters ? 0 : SettingsState.v("searchAt")

    readonly property string changed: root.focused ? root.map.recent : ""
    readonly property string scene: root.letters ? "open" : Scenes.sceneOf(root.changed) || LauncherStage.pointed

    readonly property real desk: Quickshell.screens.find(s => s.name === root.map.screen)?.height ?? (root.map.aspect > 2.6 ? 1440 : 1080)
    readonly property real stood: Math.min(root.desk, 1040)
    readonly property real mini: root.map.down / root.stood
    readonly property bool legible: root.mini * Appearance.font.size.normal >= 10
    readonly property var box: SettingsState.launcherBox(root.stood)
    readonly property real wide: Math.min(SettingsState.v(root.letters ? "alphabetW" : "launcherW"), root.map.across / root.mini - root.box.margin * 2)
    readonly property real tall: root.letters ? root.stood - root.box.margin / 2 : Math.min(root.box.tallest, sheet.height)

    readonly property var results: Scenes.SCENES.open.concat(Object.keys(Scenes.FALLBACKS), Object.keys(Scenes.KINDS), Object.keys(Scenes.ANSWERS), root.drawnElsewhere).map(k => ({
                key: k
            }))
    readonly property var drawnElsewhere: ["clip", "clipDays", "clipEnter", "clipIgnore", "webSearch", "aiOn", "aiBackend", "aiModel", "aiWeb"]

    part: "launcher"
    bottomLeft: root.letters ? root.radius * (1 - root.focal) : root.radius
    bottomRight: root.bottomLeft
    opened: Qt.rect((root.map.across - root.wide * root.mini) / 2, (root.letters ? root.box.margin / 2 : root.box.top) * root.mini, root.wide * root.mini, root.tall * root.mini)

    Item {
        anchors.fill: parent
        visible: opacity > 0
        opacity: 1 - root.focal

        SquircleRect {
            id: field

            x: root.map.gap
            y: root.map.gap + (root.height - root.map.gap * 2 - height) * (root.letters ? 1 : root.at)
            width: root.width - root.map.gap * 2
            height: root.map.titled
            radius: root.radius * 0.7
            color: root.faint

            MapLabel {
                x: Math.max(6, root.map.gap * 0.7)
                anchors.verticalCenter: parent.verticalCenter
                part: "launcher"
                named: root.map.named
                ink: root.ink
            }
        }

        Repeater {
            id: bars

            readonly property real pitch: Math.max(14, root.map.unit * 7)
            readonly property real above: field.y - root.map.gap * 1.5
            readonly property int upper: Math.max(0, Math.floor(bars.above / bars.pitch))
            readonly property int lower: Math.max(0, Math.floor((root.height - field.y - field.height - root.map.gap * 1.5) / bars.pitch))

            model: bars.upper + bars.lower

            delegate: Item {
                id: bar

                required property int index

                x: root.map.gap * 1.6
                y: bar.index < bars.lower ? field.y + field.height + root.map.gap + bar.index * bars.pitch : field.y - root.map.gap - (bar.index - bars.lower + 1) * bars.pitch + bars.pitch - height
                width: root.width - x * 2
                height: bars.pitch * 0.62

                SquircleRect {
                    id: dot

                    width: height
                    height: parent.height
                    radius: height * 0.3
                    color: bar.index === 0 ? root.ink : root.faint
                }

                MapBar {
                    anchors.verticalCenter: parent.verticalCenter
                    x: dot.width + root.map.gap * 0.8
                    map: root.map
                    width: (bar.width - x) * [0.7, 0.45, 0.6, 0.5][bar.index % 4]
                    color: bar.index === 0 ? root.ink : root.faint
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        clip: true
        visible: opacity > 0
        opacity: root.focal

        LauncherSheet {
            id: sheet

            width: root.wide
            scale: root.mini
            transformOrigin: Item.TopLeft
            scene: root.scene
            changed: root.changed
            letters: root.letters
            legible: root.legible
            box: root.box
            full: root.stood - root.box.margin / 2
            ink: root.ink
            faint: root.faint
        }
    }
}
