import QtQuick
import qs.config
import qs.components

SquircleRect {
    id: root

    property string icon: ""
    property color hue: SettingsLook.hue
    property bool on: true
    property real size: SettingsLook.plate

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    radius: Math.round(root.size * 0.28)
    color: root.on ? root.hue : Appearance.colour.fillStrong

    Icon {
        anchors.centerIn: parent
        name: root.icon
        fill: 1
        size: Math.round(root.size * SettingsLook.glyph / SettingsLook.plate)
        color: root.on ? SettingsLook.inkOn(root.hue) : Appearance.colour.textDim
    }
}
