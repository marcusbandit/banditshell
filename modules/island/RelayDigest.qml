import QtQuick
import qs.config
import qs.components
import qs.modules.notifications
import qs.services

Item {
    id: root

    Accessible.role: Accessible.Button
    Accessible.name: root.app
    Accessible.description: root.chats.length === 1 ? "1 chat" : `${root.chats.length} chats`
    Accessible.checkable: true
    Accessible.checked: root.open
    Accessible.onPressAction: root.toggled()

    property var chats: []
    property bool open: false
    property real contentLead: Appearance.padding.card

    signal toggled

    readonly property var flying: root.heads.slice(0, root.most)

    function lineFor(entry: var): Item {
        for (let i = 0; i < faceLines.count; i++) {
            const line = faceLines.itemAt(i);
            if (line?.modelData === entry)
                return line;
        }
        return null;
    }

    function faceFor(entry: var): Item {
        return root.lineFor(entry)?.faceItem ?? null;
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

    readonly property bool moving: Math.abs(shift.value - shift.target) > 0.01

    Spring {
        id: shift

        stiffness: 260
        damping: 22
        epsilon: 0.002
        target: root.open ? 1 : 0
        Component.onCompleted: shift.snap()
    }

    implicitHeight: root.pad * 2 + Math.max(root.markSize, head.height + (lines.implicitHeight + Appearance.padding.small) * (1 - root.opening))
    clip: root.moving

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

        Accessible.ignored: true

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
            Accessible.ignored: true

            anchors.left: parent.left
            anchors.right: chip.left
            anchors.rightMargin: Appearance.padding.small
            anchors.verticalCenter: parent.verticalCenter
            readonly property string age: root.newest ? Notifications.ageOf(root.newest.time) : ""

            text: age ? `${root.app}\u2009\u2022\u2009${age}` : root.app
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

                Accessible.ignored: true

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
                height: Math.max(root.faceSize, name.implicitHeight)

                readonly property Item faceItem: face

                NotificationMark {
                    id: face

                    opacity: root.moving || root.open ? 0 : 1

                    anchors.verticalCenter: parent.verticalCenter
                    entry: line.modelData
                    size: root.faceSize
                    decodeSize: Appearance.sizes.notificationBadge * 2
                    radius: root.faceSize / 2
                    power: 2
                }

                readonly property string chat: String(line.modelData.summary ?? "").split(" \u2022 ")[0]
                readonly property string preview: String(line.modelData.shownBody ?? line.modelData.body ?? "").replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim()
                readonly property Item nameItem: name
                readonly property Item previewItem: preview

                StyledText {
                    id: nameSize

                    Accessible.ignored: true

                    visible: false
                    text: line.chat
                    font.bold: true
                }

                StyledText {
                    id: name

                    Accessible.ignored: root.open

                    anchors.left: face.right
                    anchors.leftMargin: Appearance.padding.small
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(Math.ceil(nameSize.implicitWidth) + 1, line.width * 0.6)
                    text: line.chat
                    font.bold: true
                    elide: Text.ElideRight
                    opacity: root.moving || root.open ? 0 : 1
                }

                StyledText {
                    id: preview

                    Accessible.ignored: root.open

                    anchors.left: name.right
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.preview
                    color: Appearance.colour.textDim
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    opacity: Math.max(0, Math.min(1, 1 - root.opening * 2.5))
                }
            }
        }
    }
}
