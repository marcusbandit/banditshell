import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.sound
import "../../places.js" as Places

Column {
    id: root

    required property var place

    spacing: Appearance.padding.small

    LevelCover {
        active: root.visible
        kinds: ["volume"]
    }

    PagePane {
        width: root.width

        Fader {
            id: volume

            width: parent.width
            row: Places.rowFor("w:volume")
            label: "Volume"
            icon: Audio.muted || !Audio.sink ? "volume_off" : "volume_up"
            muted: Audio.muted
            level: Math.min(Audio.volume, Audio.maxVolume)
            ceiling: Audio.maxVolume
            enabled: !!Audio.sink
            opacity: enabled ? 1 : Appearance.opacity.disabled
            onMoved: v => Audio.setVolume(v)
            onMuteAsked: Audio.toggleMute()
        }

        Patchbay {
            y: volume.height + 20
            width: parent.width
            height: implicitHeight
            row: Places.rowFor("w:apps")
        }
    }

    Column {
        width: root.width
        spacing: 2

        PagePane {
            width: root.width
            joinedBottom: true

            Fader {
                id: mic

                width: parent.width
                row: Places.rowFor("micLevel")
                label: "Microphone level"
                icon: Audio.sourceMuted || !Audio.source ? "mic_off" : "mic"
                muted: Audio.sourceMuted
                level: SettingsState.v("micLevel")
                enabled: !!Audio.source
                opacity: enabled ? 1 : Appearance.opacity.disabled
                onMoved: v => SettingsState.set("micLevel", v)
                onMuteAsked: Audio.toggleSourceMute()
            }

            MicMeter {
                x: 76
                y: mic.height + 4
                width: parent.width - x
                height: implicitHeight
            }
        }

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["input"]
        }
    }

    PageRows {
        width: root.width
        refs: ["volStep", "overAmp"]
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Speakers and headphones"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Dictation"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Media keys"
    }
}
