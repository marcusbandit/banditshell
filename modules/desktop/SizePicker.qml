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

    readonly property var sizes: root.widget?.forms ?? []
    readonly property real pad: Appearance.padding.normal
    readonly property real thumbWidth: Math.round(Appearance.padding.huge * 10)
    readonly property real roomHeight: Math.round(Appearance.padding.huge * 20)
    readonly property real mark: Appearance.font.iconSize
    readonly property int restIndex: Math.max(0, root.sizes.indexOf(root.widget?.rest ?? "medium"))
    readonly property int opensIndex: Math.max(0, root.sizes.indexOf(root.widget?.opens ?? "large"))

    function settleMarks(): void {
        restAt.snap();
        opensAt.snap();
    }

    signal restPicked(string size)
    signal opensPicked(string size)

    function middleOf(index: int, height: real): real {
        const card = height >= 0 ? cards.itemAt(index) : null;
        return card ? list.y + card.y + card.height / 2 : 0;
    }

    implicitWidth: list.x + list.implicitWidth
    implicitHeight: Math.min(list.implicitHeight, root.roomHeight)

    Flickable {
        id: scroller

        anchors.fill: parent
        contentWidth: width
        contentHeight: list.implicitHeight
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds

        WheelStep {
            flick: scroller
        }

        Item {
            id: path

            readonly property real from: restAt.value
            readonly property real to: opensAt.value
            readonly property bool still: root.restIndex === root.opensIndex

            width: root.mark + root.pad * 2
            height: list.implicitHeight

            Follow {
                id: restAt

                target: root.middleOf(root.restIndex, list.implicitHeight)
                speed: Appearance.animation.revealSpeed
                epsilon: 0.5
                startsAtTarget: true
            }

            Follow {
                id: opensAt

                target: root.middleOf(root.opensIndex, list.implicitHeight)
                speed: Appearance.animation.revealSpeed
                epsilon: 0.5
                startsAtTarget: true
            }

            SquircleRect {
                visible: !path.still
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.min(path.from, path.to) + root.mark / 2
                width: 2
                height: Math.max(0, Math.abs(path.to - path.from) - root.mark)
                pill: "object"
                color: Appearance.colour.textFaint
            }

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: path.from - height / 2
                name: "push_pin"
                fill: 1
                size: root.mark
                color: Appearance.colour.text
            }

            Icon {
                visible: !path.still
                anchors.horizontalCenter: parent.horizontalCenter
                y: path.to - height / 2
                name: "touch_app"
                fill: 1
                size: root.mark
                color: Appearance.colour.text
            }
        }

        Column {
            id: list

            x: path.width

            Repeater {
                id: cards

                model: root.sizes

                onItemAdded: Qt.callLater(root.settleMarks)

                Card {}
            }
        }
    }

    component Card: Item {
        id: card

        required property string modelData
        required property int index
        readonly property string size: card.modelData
        readonly property Item face: loader.item
        readonly property var box: Placement.boxOf(card.face ? card.face.implicitWidth : 0, card.face ? card.face.implicitHeight : 0, root.grid)
        readonly property int cols: Math.max(1, Math.round((card.box.width + root.grid.gap) / root.grid.px))
        readonly property int rows: Math.max(1, Math.round((card.box.height + root.grid.gap) / root.grid.py))
        readonly property real fit: card.box.width > 0 && card.box.height > 0 ? root.thumbWidth / card.box.width : 1
        readonly property bool resting: root.restIndex === card.index
        readonly property bool opening: root.opensIndex === card.index

        implicitWidth: root.thumbWidth + root.pad * 3 + side.implicitWidth
        implicitHeight: thumb.height + root.pad * 2
        width: implicitWidth
        height: implicitHeight

        HoverHandler {
            id: hover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.restPicked(card.size)
        }

        SquircleRect {
            anchors.fill: parent
            visible: hover.hovered
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
        }

        Item {
            id: thumb

            x: root.pad
            y: root.pad
            width: root.thumbWidth
            height: Math.round(card.box.height * card.fit)

            Item {
                id: frame

                anchors.fill: parent

                GlassPanel {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * card.fit
                    backdrop: root.backdrop
                    layered: true
                    raise: 1
                }

                Item {
                    width: card.box.width
                    height: card.box.height
                    scale: card.fit
                    transformOrigin: Item.TopLeft
                    clip: true
                    enabled: false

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
                    radius: Appearance.rounding.large * card.fit
                    stroke: Appearance.colour.text
                    strokeWidth: card.resting ? 2 : 0
                }
            }
        }

        Column {
            id: side

            x: root.pad * 2 + root.thumbWidth
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.normal

            StyledText {
                text: `${card.cols} × ${card.rows}`
                color: card.resting ? Appearance.colour.text : Appearance.colour.textDim
                font.weight: card.resting ? Font.DemiBold : Font.Normal
            }

            Row {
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
    }
}
