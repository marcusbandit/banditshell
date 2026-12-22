import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    Accessible.role: root.holder?.kind === "mic" ? Accessible.Button : Accessible.ListItem
    Accessible.name: root.holder?.name ?? ""
    Accessible.description: root.holder?.line ?? ""
    Accessible.onPressAction: if (root.holder?.kind === "mic")
        root.chosen()

    required property var holder
    property real contentLead: Appearance.padding.card
    property bool joinedAbove: false
    property bool joinedBelow: false
    property real cutRound: -1

    signal chosen

    readonly property real inset: Appearance.padding.small
    readonly property real seam: 0
    readonly property real markSize: Appearance.sizes.notificationBadge
    readonly property real pad: Appearance.padding.normal

    implicitHeight: Math.max(root.markSize, words.implicitHeight) + root.pad * 2

    SquircleRect {
        x: root.inset
        width: root.width - root.inset * 2
        height: root.height
        topLeftRadius: root.joinedAbove ? root.seam : root.cutRound >= 0 ? root.cutRound : Appearance.rounding.normal
        topRightRadius: root.joinedAbove ? root.seam : root.cutRound >= 0 ? root.cutRound : Appearance.rounding.normal
        bottomLeftRadius: root.joinedBelow ? root.seam : Appearance.rounding.normal
        bottomRightRadius: root.joinedBelow ? root.seam : Appearance.rounding.normal
        color: area.containsMouse && root.holder?.kind === "mic" ? Appearance.colour.fill : Appearance.colour.tile
        cornerPower: root.cutRound >= 0 ? 2 + (Appearance.rounding.power - 2) * Math.min(1, root.cutRound / Appearance.rounding.normal) : Appearance.rounding.power
    }

    AppMark {
        id: mark

        x: root.contentLead
        anchors.verticalCenter: parent.verticalCenter
        spec: root.holder?.spec ?? ""
        fallback: root.holder?.icon ?? "apps"
        size: root.markSize
        color: Appearance.colour.text
        fits: AppIcons.fits
    }

    Column {
        id: words

        anchors.left: mark.right
        anchors.leftMargin: Appearance.padding.normal
        anchors.right: parent.right
        anchors.rightMargin: root.contentLead
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.padding.hair

        StyledText {
            Accessible.ignored: true

            width: parent.width
            text: root.holder?.name ?? ""
            elide: Text.ElideRight
        }

        StyledText {
            Accessible.ignored: true

            width: parent.width
            text: root.holder?.line ?? ""
            color: Appearance.colour.textDim
            font.pixelSize: Appearance.font.size.small
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: area

        Accessible.ignored: true

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.holder?.kind === "mic" ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.holder?.kind === "mic")
            root.chosen()
    }
}
