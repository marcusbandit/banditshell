import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SettingsTool {
    id: root

    property var keys: []
    property bool wanted: true

    readonly property var changed: root.keys.filter(k => SettingsState.offersReset(k))

    Accessible.name: "Reset to default"
    size: 30
    icon: "restart_alt"
    enabled: root.changed.length > 0
    visible: root.enabled || root.opacity > 0
    opacity: shown.value
    onClicked: root.changed.forEach(k => SettingsState.reset(k))

    Follow {
        id: shown

        target: root.enabled && (root.wanted || root.activeFocus) ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }
}
