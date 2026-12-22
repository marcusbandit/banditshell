import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property real contentLead: Appearance.padding.card

    readonly property real inset: Appearance.padding.small
    readonly property real markSize: Appearance.sizes.notificationBadge
    readonly property real pad: Appearance.padding.normal

    implicitHeight: Math.max(root.markSize, actions.implicitHeight) + root.pad * 2

    SquircleRect {
        x: root.inset
        width: root.width - root.inset * 2
        height: root.height
        radius: Appearance.rounding.normal
        color: Appearance.colour.tile
    }

    AppMark {
        id: mark

        x: root.contentLead
        anchors.verticalCenter: parent.verticalCenter
        spec: AppIcons.markFor("beeper", "")
        fallback: "image"
        size: root.markSize
        color: Appearance.colour.text
        fits: AppIcons.fits
    }

    StyledText {
        anchors.left: mark.right
        anchors.leftMargin: Appearance.padding.normal
        anchors.right: actions.left
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        text: ChatNetworks.spoken
        color: ChatNetworks.connecting === "" ? Appearance.colour.text : Appearance.colour.textDim
        elide: Text.ElideRight
    }

    Row {
        id: actions

        anchors.right: parent.right
        anchors.rightMargin: root.contentLead
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.padding.small

        Button {
            visible: ChatNetworks.connecting !== "waiting"
            text: ChatNetworks.words.connect
            style: "accent"
            onClicked: ChatNetworks.connect()
        }

        Button {
            Accessible.name: "Not now"

            icon: "close"
            style: "plate"
            onClicked: ChatNetworks.skip()
        }
    }
}
