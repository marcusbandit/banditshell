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
    readonly property real gap: Appearance.padding.large
    readonly property var boxes: [first.box, second.box, third.box]
    readonly property real tallest: Math.max(...root.boxes.map(b => b.height), 1)
    readonly property real scale: {
        const tall = Math.max(...root.boxes.map(b => b.height), 1);
        const wide = root.boxes.reduce((sum, b) => sum + b.width, 0) || 1;
        return Math.min(1, root.roomHeight / tall, (root.roomWidth - root.gap * 2) / wide);
    }

    signal restPicked(string size)
    signal opensPicked(string size)

    implicitWidth: cards.implicitWidth
    implicitHeight: cards.implicitHeight

    Row {
        id: cards

        spacing: root.gap

        Card {
            id: first

            size: root.sizes[0]
        }

        Card {
            id: second

            size: root.sizes[1]
        }

        Card {
            id: third

            size: root.sizes[2]
        }
    }

    component Card: Column {
        id: card

        required property string size
        readonly property Item face: loader.item
        readonly property var box: Placement.boxOf(card.face ? card.face.implicitWidth : 0, card.face ? card.face.implicitHeight : 0, root.grid)
        readonly property bool resting: root.widget?.rest === card.size
        readonly property bool opening: root.widget?.opens === card.size

        spacing: Appearance.padding.normal

        StyledText {
            text: `${Math.round(card.box.width)} × ${Math.round(card.box.height)}`
            color: card.resting ? Appearance.colour.text : Appearance.colour.textFaint
            font.pixelSize: Appearance.font.size.small
            font.weight: card.resting ? Font.DemiBold : Font.Normal
        }

        Item {
            width: frame.width
            height: Math.round(root.tallest * root.scale)

            Item {
                id: frame

                y: parent.height - height
                width: Math.round(card.box.width * root.scale)
                height: Math.round(card.box.height * root.scale)

                GlassPanel {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * root.scale
                    backdrop: root.backdrop
                    raise: preview.containsMouse ? 0.25 : 0
                }

                Item {
                    width: card.box.width
                    height: card.box.height
                    scale: root.scale
                    transformOrigin: Item.TopLeft
                    clip: true

                    Loader {
                        id: loader

                        x: (card.box.width - width) / 2
                        y: (card.box.height - height) / 2
                        width: item ? item.implicitWidth : 0
                        height: item ? item.implicitHeight : 0
                        sourceComponent: root.widget ? root.widget.faceOf(card.size) : null
                    }
                }

                MouseArea {
                    id: preview

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.restPicked(card.size)
                }
            }
        }

        Row {
            spacing: Appearance.padding.small

            Button {
                text: "Rest"
                icon: "push_pin"
                iconFill: card.resting ? 1 : 0
                style: card.resting ? "accent" : "ring"
                onClicked: root.restPicked(card.size)
            }

            Button {
                text: "Click"
                icon: "touch_app"
                iconFill: card.opening ? 1 : 0
                style: card.opening ? "accent" : "ring"
                onClicked: root.opensPicked(card.size)
            }
        }
    }
}
