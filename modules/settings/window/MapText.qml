import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string text: ""
    property color ink: Appearance.colour.text
    property real room: 1000
    property real tall: 1000
    property bool big: false

    readonly property real fit: Math.min(1, root.room / Math.max(1, words.implicitWidth), root.tall / Math.max(1, words.implicitHeight))

    implicitWidth: words.implicitWidth * root.fit
    implicitHeight: words.implicitHeight * root.fit

    StyledText {
        id: words

        Accessible.ignored: true
        anchors.centerIn: parent
        text: root.text
        scale: root.fit
        color: root.ink
        font.weight: Font.Bold
        font.pixelSize: root.big ? Appearance.font.size.large : Appearance.font.size.normal
    }
}
