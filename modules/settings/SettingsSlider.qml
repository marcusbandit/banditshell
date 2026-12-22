import QtQuick
import qs.config
import qs.components

Row {
    id: root

    property alias value: bar.value
    property alias from: bar.from
    property alias to: bar.to
    property alias step: bar.step
    property alias wheelStep: bar.wheelStep
    property alias warnAbove: bar.warnAbove
    property string text: ""
    property real trackWidth: 180

    readonly property alias held: bar.held

    signal moved(real value)

    spacing: Appearance.padding.small

    SettingsTrack {
        id: bar

        Accessible.name: root.Accessible.name

        anchors.verticalCenter: parent.verticalCenter
        width: root.trackWidth
        enabled: root.enabled
        onMoved: v => root.moved(v)
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(64, implicitWidth)
        horizontalAlignment: Text.AlignRight
        text: root.text
        color: Appearance.colour.textDim
    }
}
