import QtQuick
import qs.config
import qs.components
import qs.modules.settings

StagePart {
    id: root

    readonly property bool island: SettingsState.v("notifPlace") === "island"

    readonly property real resting: SettingsState.v("dnd") ? 0.3 : 1

    part: "notifications"
    width: root.island ? 420 : Appearance.sizes.notificationWidth
    height: words.implicitHeight + Appearance.padding.card * 2
    x: place.value * (root.stage.width - width) / 2 + (1 - place.value) * (root.stage.width - width - root.stage.inset)
    y: root.stage.inset

    Follow {
        id: place

        target: root.island ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.001
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: Appearance.rounding.large
        bottomRightRadius: root.island ? Appearance.rounding.large : 0
        color: Appearance.colour.surfaceSolid
    }

    Icon {
        id: mark

        x: Appearance.padding.large
        anchors.verticalCenter: parent.verticalCenter
        name: "chat_bubble"
        fill: 1
        size: Appearance.icon.huge
    }

    Column {
        id: words

        anchors.verticalCenter: parent.verticalCenter
        x: mark.x + mark.width + Appearance.padding.card
        width: root.width - x - Appearance.padding.normal

        StageText {
            width: parent.width
            text: "Alex Example"
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        StageText {
            width: parent.width
            text: "Are we still on for eight?"
            color: Appearance.colour.textDim
            elide: Text.ElideRight
        }
    }
}
