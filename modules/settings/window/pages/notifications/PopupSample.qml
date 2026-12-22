import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SquircleRect {
    id: root

    property real seconds: 5

    function play(): void {
        drain.left = 1;
        if (!Appearance.still)
            drain.restart();
    }

    onSecondsChanged: root.play()
    Component.onCompleted: root.play()

    height: 72
    radius: Appearance.rounding.normal
    color: Appearance.colour.fillStrong
    clip: false

    FrameAnimation {
        id: drain

        property real left: 1

        onTriggered: {
            drain.left = Math.max(0, drain.left - drain.frameTime / Math.max(1, root.seconds));
            if (drain.left > 0)
                return;
            drain.stop();
            drain.left = 1;
        }
    }

    SettingsPlate {
        id: plate

        x: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        icon: "mail"
        hue: Appearance.colour.text
        size: 36
    }

    Column {
        x: plate.x + plate.width + Appearance.padding.normal
        width: root.width - x - Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
            Accessible.ignored: true
            width: parent.width
            text: "Alex Example"
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }

        StyledText {
            Accessible.ignored: true
            width: parent.width
            text: "The train is at ten"
            elide: Text.ElideRight
            color: Appearance.colour.textDim
        }
    }

    SquircleRect {
        x: Appearance.rounding.normal
        y: root.height - height - 4
        width: (root.width - x * 2) * drain.left
        height: 3
        pill: "place"
        color: Appearance.colour.text
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        onClicked: root.play()
    }
}
