import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.settings

FloatingWindow {
    id: root

    title: SettingsView.home ? "Settings" : `Settings, ${SettingsView.title}`
    implicitWidth: 1440
    implicitHeight: 900
    minimumSize: Qt.size(420, 520)
    color: Appearance.colour.surfaceSolid

    onClosed: Settings.hide()

    SettingsApp {
        anchors.fill: parent
        screen: root.screen?.name ?? ""
        aspect: root.screen ? root.screen.width / Math.max(1, root.screen.height) : 16 / 9
    }
}
