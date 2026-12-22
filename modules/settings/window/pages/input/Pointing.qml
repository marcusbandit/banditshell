pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window

Item {
    id: root

    property string speedKey: ""
    property var keys: []
    property string icon: ""
    property bool beside: false

    readonly property real half: root.beside ? (root.width - 32) / 2 : root.width

    height: root.beside ? Math.max(pad.height, controls.height) : pad.height + 20 + controls.height

    PointerPad {
        id: pad

        width: root.half
        speed: Number(SettingsState.v(root.speedKey)) || 0
        applied: Number(SettingsState.hyprValues["input:sensitivity"]) || 0
    }

    Column {
        id: controls

        x: root.beside ? root.half + 32 : 0
        y: root.beside ? 0 : pad.height + 20
        width: root.half
        spacing: Appearance.padding.large

        PageSlider {
            width: parent.width
            key: root.speedKey
        }

        Repeater {
            model: root.keys

            delegate: PageControl {
                required property string modelData

                width: controls.width
                key: modelData
            }
        }
    }
}
