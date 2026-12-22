import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Knob {
    id: root

    readonly property var next: root.choices.findIndex(o => o[0] > root.value + 0.001)
    readonly property int before: root.choices.reduce((at, o, i) => o[0] < root.value - 0.001 ? i : at, -1)

    SquircleRect {
        width: root.width
        height: SettingsLook.control
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        rim: 1

        SettingsTool {
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            Accessible.name: "Decrease scale"
            icon: "remove"
            tip: "smaller"
            enabled: root.before >= 0
            onClicked: root.pick(root.before)
        }

        StyledText {
            anchors.centerIn: parent
            text: `${Math.round(root.value * 100)}%`
            font.weight: Font.DemiBold
        }

        SettingsTool {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            Accessible.name: "Increase scale"
            icon: "add"
            tip: "larger"
            enabled: root.next >= 0
            onClicked: root.pick(root.next)
        }
    }
}
