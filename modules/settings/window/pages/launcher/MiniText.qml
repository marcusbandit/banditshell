import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string text: ""
    property color ink: Appearance.colour.text
    property bool legible: true
    property bool big: true
    property bool bold: false
    property real room: 10000

    readonly property real wanted: words.implicitWidth

    width: Math.min(root.room, root.wanted)
    height: words.implicitHeight

    StyledText {
        id: words

        Accessible.ignored: true
        visible: root.legible
        width: root.width
        elide: Text.ElideRight
        text: root.text
        color: root.ink
        renderType: Text.CurveRendering
        font.weight: root.bold ? Font.DemiBold : Font.Normal
        font.pixelSize: root.big ? Appearance.font.size.normal : Appearance.font.size.small
    }

    SquircleRect {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.legible && root.text !== ""
        width: root.width
        height: parent.height * 0.42
        pill: "place"
        color: Qt.alpha(root.ink, 0.5)
    }
}
