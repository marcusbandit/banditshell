pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

PagePane {
    id: root

    property var row: Places.rowFor("wallTransition")

    readonly property real aspect: Math.max(1.4, Math.min(2.4, Wallpaper.screenAspect(Settings.screenName) || 16 / 9))
    readonly property string shown: Wallpaper.currentOn(Settings.screenName)
    readonly property string other: Wallpaper.available.find(p => p !== root.shown && Wallpaper.kindOf(p) === "still") ?? root.shown

    pad: 14
    joinedBottom: true

    Row {
        spacing: SettingsLook.gap

        Repeater {
            model: [["pixels", "Pixels"], ["reveal", "Reveal"]]

            delegate: PickCard {
                id: card

                required property var modelData

                width: (root.width - root.pad * 2 - SettingsLook.gap) / 2
                drawn: Math.round((width - inset * 2) / root.aspect)
                label: card.modelData[1]
                on: SettingsState.v("wallTransition") === card.modelData[0]
                onPicked: SettingsState.set("wallTransition", card.modelData[0])

                ChangeStage {
                    anchors.fill: parent
                    pixels: card.modelData[0] === "pixels"
                    first: Wallpaper.faceOf(root.shown)
                    second: Wallpaper.faceOf(root.other)
                    wanted: card.on || card.hovered
                    time: SettingsState.v("wallReveal")
                }
            }
        }
    }
}
