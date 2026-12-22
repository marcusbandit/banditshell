pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire
import qs.config
import qs.components
import qs.services

Item {
    id: root

    readonly property int count: Math.max(8, Math.floor((root.width + 4) / 12))
    readonly property real heard: Audio.sourceMuted ? 0 : Math.min(1, Math.sqrt(Math.max(0, monitor.peak)))

    Accessible.role: Accessible.ProgressBar
    Accessible.name: "Microphone picks up"

    implicitHeight: 16

    PwNodePeakMonitor {
        id: monitor

        node: Audio.source
        enabled: root.visible && !Audio.sourceMuted && !!Audio.source
    }

    Follow {
        id: shown

        target: root.heard
        speed: Appearance.animation.trackSpeed
        epsilon: 0.004
    }

    Repeater {
        model: root.count

        delegate: SquircleRect {
            id: bar

            required property int index

            x: bar.index * (root.width + 4) / root.count
            width: (root.width + 4) / root.count - 4
            height: root.height
            radius: 2
            color: bar.index < Math.ceil(shown.value * root.count) ? Appearance.colour.text : Appearance.colour.fillStrong
        }
    }
}
