pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Column {
    id: root

    property var row: ({})

    readonly property var streams: Audio.playing.concat(Audio.recording)

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    SettingsRowFrame {
        width: root.width
        visible: root.streams.length === 0
        card: true
        interactive: false
        icon: "music_off"
        label: "Nothing is playing"
        detail: "apps show up here while they make sound"
        onPointed: SettingsView.hovered = root.row
    }

    Repeater {
        id: streams

        model: root.streams

        delegate: SettingsRowFrame {
            id: app

            required property var modelData
            required property int index

            readonly property bool listening: Audio.recording.indexOf(app.modelData) >= 0
            readonly property real level: Audio.streamVolume(app.modelData)

            width: root.width
            card: true
            joinedAbove: app.index > 0
            joinedBelow: app.index < streams.count - 1
            looseAbove: app.index > 0 && (streams.itemAt(app.index - 1)?.loose ?? false)
            looseBelow: app.index < streams.count - 1 && (streams.itemAt(app.index + 1)?.loose ?? false)
            icon: app.listening ? "mic" : "graphic_eq"
            label: Audio.streamLabel(app.modelData)
            detail: Audio.streamMuted(app.modelData) ? "muted" : app.listening ? "listening" : "playing"
            interactive: false
            onPointed: SettingsView.hovered = root.row
            lead: app.listening ? null : mark

            Component {
                id: mark

                AppMark {
                    spec: AppIcons.markFor(Audio.streamBinary(app.modelData) || Audio.streamLabel(app.modelData), "colour")
                    fallback: "graphic_eq"
                    color: Appearance.colour.textDim
                }
            }

            SettingsSlider {
                Accessible.name: app.label
                anchors.verticalCenter: parent.verticalCenter
                value: app.level
                from: 0
                to: 1
                step: 0.01
                wheelStep: Config.values.volume.step
                text: `${Math.round(app.level * 100)}%`
                onMoved: v => Audio.setStreamVolume(app.modelData, v)
            }
        }
    }
}
