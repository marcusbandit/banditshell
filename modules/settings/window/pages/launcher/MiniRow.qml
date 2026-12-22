import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string icon: ""
    property string mark: ""
    property string result: ""
    property string detail: ""
    property real iconSize: 36
    property bool chosen: false
    property bool legible: true
    property bool round: false
    property real inset: Appearance.padding.normal

    readonly property color ink: Appearance.colour.text

    SquircleRect {
        anchors.fill: parent
        visible: root.chosen
        radius: Appearance.rounding.normal
        color: Appearance.colour.fillStronger
    }

    Item {
        id: glyph

        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        width: root.iconSize
        height: root.iconSize

        SquircleRect {
            anchors.fill: parent
            visible: root.round
            pill: "object"
            color: Appearance.colour.fillStrong
        }

        Icon {
            anchors.centerIn: parent
            visible: root.icon !== ""
            name: root.icon
            fill: 1
            size: root.iconSize * (root.round ? 0.55 : 0.82)
            color: root.ink
        }

        AppMark {
            anchors.centerIn: parent
            visible: root.icon === ""
            spec: root.mark
            size: root.iconSize * (root.round ? 0.62 : 1)
            color: root.ink
        }
    }

    MiniText {
        id: said

        anchors.verticalCenter: parent.verticalCenter
        x: glyph.x + glyph.width + Appearance.padding.normal
        room: root.width - x - root.inset - (tail.width ? tail.width + Appearance.padding.normal : 0)
        text: root.result
        legible: root.legible
        ink: root.chosen ? root.ink : Appearance.colour.textDim
    }

    MiniText {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: root.inset
        anchors.verticalCenter: parent.verticalCenter
        room: root.width * 0.34
        text: root.detail
        legible: root.legible
        big: false
        ink: Appearance.colour.textDim
    }
}
