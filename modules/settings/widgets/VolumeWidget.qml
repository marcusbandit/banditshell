import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

SettingsRowFrame {
    id: root

    property var row: ({})

    readonly property real ceiling: Audio.maxVolume
    readonly property real level: Math.min(Audio.volume, root.ceiling)

    width: parent ? parent.width : 0
    card: true
    label: "Volume"
    interactive: false
    onPointed: SettingsView.hovered = root.row

    below: Component {
        SettingsTrack {
            Accessible.name: root.label

            value: root.level
            from: 0
            to: root.ceiling
            step: 0.01
            wheelStep: Config.values.volume.step
            warnAbove: root.ceiling > 1 ? 1 : root.ceiling
            onMoved: v => Audio.setVolume(v)
        }
    }

    LevelCover {
        active: root.visible
        kinds: ["volume"]
    }

    SettingsTool {
        anchors.verticalCenter: parent.verticalCenter
        icon: Audio.muted ? "volume_off" : "volume_up"
        tip: Audio.muted ? "unmute" : "mute"
        on: Audio.muted
        onClicked: Audio.toggleMute()
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Audio.muted ? "Muted" : `${Math.round(root.level * 100)}%`
        color: Appearance.colour.textDim
    }
}
