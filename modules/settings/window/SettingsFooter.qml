import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property real margin: SettingsLook.margin

    Accessible.role: Accessible.ToolBar
    Accessible.name: "Preview options"

    SquircleRect {
        anchors.fill: parent
        radius: 0
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.05)
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Appearance.colour.fillStrong
    }

    UndoChip {
        x: root.margin
        anchors.verticalCenter: parent.verticalCenter
        room: live.x - x - root.margin
    }

    MouseArea {
        id: live

        Accessible.ignored: true

        anchors.right: parent.right
        anchors.rightMargin: root.margin
        width: name.implicitWidth + Appearance.padding.normal + toggle.width
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: SettingsView.live = !SettingsView.live

        StyledText {
            id: name

            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            text: "Live preview"
            font.weight: Font.DemiBold
        }

        Toggle {
            id: toggle

            Accessible.name: name.text
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            zoom: 1.15
            hue: SettingsLook.hue
            ink: SettingsLook.inkOn(SettingsLook.hue)
            checked: SettingsView.live
            onToggled: SettingsView.live = !SettingsView.live
        }
    }
}
