import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../places.js" as Places

Row {
    id: root

    property string part: ""
    property color ink: Appearance.colour.text
    property color mark: SettingsLook.hueOf(root.part)
    property bool named: true
    property real glyph: 20 * SettingsState.v("iconScale")

    readonly property var place: Places.PLACE_BY_ID[root.part]
    readonly property real full: root.glyph + (root.named ? root.spacing + words.implicitWidth : 0)

    spacing: Appearance.padding.small

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.place.icon
        fill: 1
        size: root.glyph
        color: root.mark
    }

    StyledText {
        id: words

        Accessible.ignored: true
        anchors.verticalCenter: parent.verticalCenter
        visible: root.named
        text: root.place.name
        font.weight: Font.Bold
        color: root.ink
    }
}
