pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "../places.js" as Places

Item {
    id: root

    property string pointed: ""
    property bool upright: false

    readonly property var parts: Places.PLACES.filter(p => p.part)
    readonly property int columns: root.upright ? 1 : root.width < 900 ? (root.width < 560 ? 2 : 4) : root.parts.length
    readonly property int lines: Math.ceil(root.parts.length / root.columns)
    readonly property real rowHeight: root.upright ? (root.height - (root.lines - 1) * 2) / root.lines : 52

    signal picked(string part)
    signal hovered(string part)
    signal unhovered(string part)

    implicitHeight: root.upright ? 0 : root.lines * 54 - 2

    Repeater {
        model: root.parts

        delegate: SquircleRect {
            id: seg

            required property var modelData
            required property int index

            Accessible.role: Accessible.Button
            Accessible.name: seg.modelData.name
            Accessible.onPressAction: root.picked(seg.modelData.id)

            readonly property int line: Math.floor(seg.index / root.columns)
            readonly property int column: seg.index % root.columns
            readonly property int across: seg.line === root.lines - 1 ? root.parts.length - seg.line * root.columns : root.columns
            readonly property bool hot: root.pointed === seg.modelData.id
            readonly property real round: Appearance.rounding.large * 0.8

            width: (root.width - (seg.across - 1) * 2) / seg.across
            height: root.rowHeight
            x: seg.column * (width + 2)
            y: seg.line * (height + 2)
            topLeftRadius: seg.line === 0 && seg.column === 0 ? seg.round : 0
            topRightRadius: seg.line === 0 && seg.column === seg.across - 1 ? seg.round : 0
            bottomLeftRadius: seg.line === root.lines - 1 && seg.column === 0 ? seg.round : 0
            bottomRightRadius: seg.line === root.lines - 1 && seg.column === seg.across - 1 ? seg.round : 0
            color: Appearance.blend(Appearance.colour.tile, Appearance.colour.chosen, lit.value)

            Follow {
                id: lit

                target: seg.hot ? 1 : 0
                speed: Appearance.animation.snapSpeed
                epsilon: Appearance.animation.fadeEpsilon
            }

            Row {
                x: root.upright ? 20 : (seg.width - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                spacing: Appearance.padding.small

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: seg.modelData.icon
                    size: Appearance.icon.normal * 1.1
                    color: label.color
                }

                StyledText {
                    id: label

                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    text: seg.modelData.name
                    font.weight: Font.Medium
                    color: seg.hot ? Appearance.colour.onChosen : Appearance.colour.text
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hovered(seg.modelData.id)
                onExited: root.unhovered(seg.modelData.id)
                onClicked: root.picked(seg.modelData.id)
            }
        }
    }
}
