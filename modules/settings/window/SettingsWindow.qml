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
        desk: root.screen ? Qt.size(Math.max(root.width, root.screen.width), Math.max(root.height, root.screen.height)) : Qt.size(root.width, root.height)
        aspect: root.screen ? root.screen.width / Math.max(1, root.screen.height) : 16 / 9
    }
}
