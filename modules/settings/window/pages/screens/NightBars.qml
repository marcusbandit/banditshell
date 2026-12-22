pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "evening.js" as Evening

Item {
    id: root

    property int count: 48
    property real gap: 3

    readonly property string mode: SettingsState.v("nightSched")
    readonly property real strength: SettingsState.v("warmth") / 100
    readonly property var span: Display.warmWindow
    readonly property bool bounded: !!root.span && isFinite(root.span.start) && isFinite(root.span.end)
    readonly property int from: root.mode === "set times" ? SettingsState.v("warmFrom") : root.bounded ? root.minuteOf(root.span.start) : 0
    readonly property int to: root.mode === "set times" ? SettingsState.v("warmTo") : root.bounded ? root.minuteOf(root.span.end) : 0
    readonly property bool timed: root.mode === "set times" ? root.from !== root.to : root.mode === "sunset" && root.bounded
    readonly property color warm: Appearance.blend(Appearance.colour.text, SettingsLook.orange, 0.35 + 0.65 * root.target)
    readonly property real target: root.timed && (Display.easing || !Display.warm) ? (Display.neutral - Display.lastWarm) / Math.max(1, Display.neutral - Display.warmest) : root.strength

    function minuteOf(at: real): int {
        const when = new Date(at);
        return when.getHours() * 60 + when.getMinutes();
    }

    Repeater {
        model: root.count

        delegate: SquircleRect {
            id: bar

            required property int index

            readonly property real warmth: root.timed ? Evening.fraction(Evening.minutesAt((bar.index + 0.5) / root.count, 5), root.from, root.to, SettingsState.v("warmEase")) : root.strength > 0 ? 1 : 0

            Follow {
                id: rise

                target: bar.warmth * (0.35 + 0.65 * root.target)
                speed: Appearance.animation.revealSpeed
                epsilon: 0.004
                startsAtTarget: true
            }

            x: bar.index * (root.width + root.gap) / root.count
            y: root.height - height
            width: (root.width + root.gap) / root.count - root.gap
            height: Math.max(4, root.height * rise.value)
            radius: Math.min(3, width / 2)
            color: Appearance.blend(Appearance.colour.fillStronger, root.warm, Math.min(1, rise.value * 3))
        }
    }
}
