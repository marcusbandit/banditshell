import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window

Item {
    id: root

    property string label: ""
    property string icon: ""
    property bool muted: false
    property real level: 0
    property real ceiling: 1
    property var row: ({})
    property Item under: null

    signal moved(real level)
    signal muteAsked

    implicitHeight: 72

    PageSetting {
        Accessible.ignored: true
        anchors.fill: parent
        headed: false
        row: root.row
        z: -1
    }

    MuteButton {
        id: mute

        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        label: root.muted ? `Unmute ${root.label.toLowerCase()}` : `Mute ${root.label.toLowerCase()}`
        on: !root.muted
        onClicked: root.muteAsked()
    }

    StyledText {
        id: name

        Accessible.ignored: true
        x: mute.width + 20
        y: 4
        width: parent.width - x - reading.width - 12
        text: root.label
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    StyledText {
        id: reading

        anchors.right: parent.right
        y: 4
        text: root.muted ? "Muted" : `${Math.round(root.level * 100)}%`
        color: Appearance.colour.textDim
    }

    SettingsTrack {
        Accessible.name: root.label
        x: name.x
        y: 4 + Appearance.font.line.small + 2
        width: parent.width - x
        value: Math.min(root.level, root.ceiling)
        to: root.ceiling
        step: 0.01
        wheelStep: SettingsState.v("volStep")
        warnAbove: root.ceiling > 1 ? 1 : root.ceiling
        hue: root.muted ? Appearance.colour.textFaint : Appearance.colour.chosen
        onMoved: v => root.moved(v)
    }
}
