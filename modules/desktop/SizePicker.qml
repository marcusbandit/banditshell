pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "placement.js" as Placement

Item {
    id: root

    required property Item widget
    required property var grid
    property GlassSource backdrop: null
    property real roomWidth: 1200
    property real roomHeight: 360

    readonly property var sizes: ["small", "medium", "large"]
    readonly property var cards: [first, second, third]
    readonly property real gap: Appearance.padding.huge
    readonly property real pad: Appearance.padding.large
    readonly property var boxes: [first.box, second.box, third.box]
    readonly property real tallest: Math.max(...root.boxes.map(b => b.height), 1)
    readonly property real scale: {
        const wide = root.boxes.reduce((sum, b) => sum + b.width, 0) || 1;
        return Math.min(1, root.roomHeight / root.tallest, (root.roomWidth - root.gap * 2 - root.pad * 2) / wide);
    }
    readonly property int restIndex: Math.max(0, root.sizes.indexOf(root.widget?.rest ?? "medium"))
    readonly property int opensIndex: Math.max(0, root.sizes.indexOf(root.widget?.opens ?? "large"))

    signal restPicked(string size)
    signal opensPicked(string size)

    function middleOf(index: int): real {
        const card = root.cards[index];
        return card ? shelf.x + card.x + card.width / 2 : 0;
    }

    implicitWidth: shelf.implicitWidth + root.pad * 2
    implicitHeight: shelf.y + shelf.implicitHeight + path.height + root.pad

    Row {
        id: shelf

        x: root.pad
        y: root.pad
        spacing: root.gap

        Card {
            id: first

            index: 0
        }

        Card {
            id: second

            index: 1
        }

        Card {
            id: third

            index: 2
        }
    }

    Item {
        id: path

        readonly property real from: restAt.value
        readonly property real to: opensAt.value
        readonly property bool still: root.restIndex === root.opensIndex
        readonly property real mark: Appearance.font.iconSize

        y: shelf.y + shelf.height + Appearance.padding.normal
        width: root.width
        height: path.mark + Appearance.padding.small

        Follow {
            id: restAt

            target: root.middleOf(root.restIndex)
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            startsAtTarget: true
        }

        Follow {
            id: opensAt

            target: root.middleOf(root.opensIndex)
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            startsAtTarget: true
        }

        SquircleRect {
            visible: !path.still
            x: Math.min(path.from, path.to) + path.mark / 2
            width: Math.max(0, Math.abs(path.to - path.from) - path.mark)
            height: 2
            anchors.verticalCenter: parent.verticalCenter
            pill: "object"
            color: Appearance.colour.textFaint
        }

        Icon {
            x: path.from - width / 2
            anchors.verticalCenter: parent.verticalCenter
            name: "push_pin"
            fill: 1
            size: path.mark
            color: Appearance.colour.text
        }

        Icon {
            visible: !path.still
            x: path.to - width / 2
            anchors.verticalCenter: parent.verticalCenter
            name: "touch_app"
            fill: 1
            size: path.mark
            color: Appearance.colour.text
        }
    }

    component Card: Column {
        id: card

        required property int index
        readonly property string size: root.sizes[card.index]
        readonly property Item face: loader.item
        readonly property var box: Placement.boxOf(card.face ? card.face.implicitWidth : 0, card.face ? card.face.implicitHeight : 0, root.grid)
        readonly property int cols: Math.max(1, Math.round((card.box.width + root.grid.gap) / root.grid.px))
        readonly property int rows: Math.max(1, Math.round((card.box.height + root.grid.gap) / root.grid.py))
        readonly property bool resting: root.restIndex === card.index
        readonly property bool opening: root.opensIndex === card.index
        readonly property bool hovered: hover.hovered

        spacing: Appearance.padding.normal

        Item {
            width: Math.max(frame.width, choices.width)
            height: Math.round(root.tallest * root.scale)

            Item {
                id: frame

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: Math.round(card.box.width * root.scale)
                height: Math.round(card.box.height * root.scale)

                GlassPanel {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * root.scale
                    backdrop: root.backdrop
                    layered: true
                    raise: 1
                }

                Item {
                    width: card.box.width
                    height: card.box.height
                    scale: root.scale
                    transformOrigin: Item.TopLeft
                    clip: true
                    opacity: card.resting || card.opening || card.hovered ? 1 : 0.8

                    Loader {
                        id: loader

                        x: (card.box.width - width) / 2
                        y: (card.box.height - height) / 2
                        width: item ? item.implicitWidth : 0
                        height: item ? item.implicitHeight : 0
                        sourceComponent: root.widget ? root.widget.faceOf(card.size) : null
                    }
                }

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * root.scale
                    stroke: Appearance.colour.text
                    strokeWidth: card.resting ? 2 : 0
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.restPicked(card.size)
                }
            }
        }

        Item {
            width: parent.width
            height: choices.height

            StyledText {
                anchors.centerIn: parent
                visible: !card.hovered
                text: `${card.cols} × ${card.rows}`
                color: card.resting ? Appearance.colour.text : Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }

            Row {
                id: choices

                anchors.horizontalCenter: parent.horizontalCenter
                visible: card.hovered
                spacing: Appearance.padding.small

                Button {
                    icon: "push_pin"
                    iconFill: card.resting ? 1 : 0
                    style: card.resting ? "accent" : "ring"
                    onClicked: root.restPicked(card.size)
                }

                Button {
                    icon: "touch_app"
                    iconFill: card.opening ? 1 : 0
                    style: card.opening ? "accent" : "ring"
                    onClicked: root.opensPicked(card.size)
                }
            }
        }

        HoverHandler {
            id: hover
        }
    }
}
