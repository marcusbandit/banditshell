import QtQuick
import qs.config
import qs.components
import qs.modules.notifications
import qs.services
import "../../components/markup.js" as Markup

Item {
    id: root

    property var chats: []
    property bool open: false
    property real contentLead: Appearance.padding.card

    signal toggled

    readonly property var flying: root.heads.slice(0, root.most)

    function faceFor(entry: var): Item {
        for (let i = 0; i < faceLines.count; i++) {
            const line = faceLines.itemAt(i);
            if (line?.modelData === entry)
                return line.faceItem;
        }
        return null;
    }

    readonly property int most: 4
    readonly property var heads: root.chats.map(g => g.entries.find(e => !e.leaving) ?? g.entries[0]).filter(e => !!e)
    readonly property var newest: root.heads.reduce((best, e) => !best || e.time > best.time ? e : best, null)
    readonly property string app: root.newest?.appName ?? ""

    readonly property real inset: Appearance.padding.small
    readonly property real pad: Appearance.padding.normal
    readonly property real markSize: Appearance.sizes.notificationBadge
    readonly property real faceSize: Appearance.font.line.small
    readonly property real textX: root.contentLead + root.markSize + Appearance.padding.normal

    readonly property real opening: shift.value
    readonly property real openHeight: root.pad * 2 + Math.max(root.markSize, head.height)

    Travel {
        id: shift

        epsilon: 0.004
        target: root.open ? 1 : 0
        Component.onCompleted: shift.snap()
    }

    implicitHeight: root.pad * 2 + Math.max(root.markSize, head.height + (lines.implicitHeight + Appearance.padding.small) * (1 - root.opening))
    clip: root.opening > 0.001 && root.opening < 0.999

    SquircleRect {
        x: root.inset
        width: root.width - root.inset * 2
        height: root.height
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        opacity: area.containsMouse ? 1 - root.opening : 0
        visible: opacity > 0.01
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    AppMark {
        x: root.contentLead
        y: root.pad
        spec: AppIcons.markFor(root.app, "")
        fallback: "forum"
        size: root.markSize
        color: Appearance.colour.text
        fits: AppIcons.fits
    }

    Item {
        id: head

        x: root.textX
        y: root.pad
        width: root.width - root.textX - root.contentLead
        height: Math.max(Appearance.font.line.small, chip.height)

        StyledText {
            anchors.left: parent.left
            anchors.right: chip.left
            anchors.rightMargin: Appearance.padding.small
            anchors.verticalCenter: parent.verticalCenter
            text: root.newest ? `${root.app} · ${Notifications.ageOf(root.newest.time)}` : root.app
            color: Appearance.colour.textDim
            elide: Text.ElideRight
        }

        Item {
            id: chip

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: count.implicitWidth + arrow.width + Appearance.padding.small * 2
            height: Appearance.font.line.small

            SquircleRect {
                anchors.fill: parent
                pill: "object"
                color: Appearance.colour.fillStrong
            }

            StyledText {
                id: count

                x: Appearance.padding.small
                anchors.verticalCenter: parent.verticalCenter
                text: root.chats.length
            }

            Icon {
                id: arrow

                anchors.left: count.right
                anchors.verticalCenter: parent.verticalCenter
                name: "expand_more"
                size: Appearance.font.size.small
                rotation: 180 * root.opening
                color: Appearance.colour.textDim
            }
        }
    }

    Column {
        id: lines

        x: root.textX
        y: head.y + head.height + Appearance.padding.small - Appearance.padding.normal * root.opening
        width: head.width
        spacing: Appearance.padding.small
        opacity: Math.max(0, 1 - root.opening * 1.6)
        visible: opacity > 0.001

        Repeater {
            id: faceLines

            model: root.heads.slice(0, root.most)

            Item {
                id: line

                required property var modelData

                width: lines.width
                height: Math.max(root.faceSize, said.implicitHeight)

                readonly property Item faceItem: face

                NotificationMark {
                    id: face

                    opacity: root.opening > 0.001 ? 0 : 1

                    anchors.verticalCenter: parent.verticalCenter
                    entry: line.modelData
                    size: root.faceSize
                    decodeSize: Appearance.sizes.notificationBadge * 2
                    radius: root.faceSize / 2
                    power: 2
                }

                StyledText {
                    id: said

                    anchors.left: face.right
                    anchors.leftMargin: Appearance.padding.small
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.StyledText
                    text: `<b>${Markup.escape(String(line.modelData.summary ?? "").split(" • ")[0])}</b>&nbsp;&nbsp;<font color="${Appearance.colour.textDim}">${String(line.modelData.shownBody ?? line.modelData.body ?? "").replace(/<[^>]*>/g, " ")}</font>`
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
        }
    }
}
