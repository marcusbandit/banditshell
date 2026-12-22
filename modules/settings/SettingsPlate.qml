import QtQuick
import qs.config
import qs.components

SquircleRect {
    id: root

    property string icon: ""
    property color hue: SettingsLook.hueOf(SettingsView.current)
    property bool on: false
    property real size: SettingsLook.plate

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    pill: "object"
    color: root.on ? Appearance.colour.chosen : Appearance.colour.fillStrong
    rim: root.on ? 0 : 1

    Icon {
        anchors.centerIn: parent
        name: root.icon
        fill: 1
        size: Math.round(root.size * SettingsLook.glyph / SettingsLook.plate)
        color: root.on ? Appearance.colour.onChosen : root.hue
    }
}
