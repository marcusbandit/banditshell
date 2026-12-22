import QtQuick
import qs.config
import qs.components

Column {
    id: root

    property string title: ""
    default property alias content: inside.data

    topPadding: root.title ? 0 : Appearance.padding.small

    StyledText {
        Accessible.role: Accessible.Heading
        Accessible.name: text
        x: 20
        height: 56
        width: root.width - 40
        visible: root.title !== ""
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: root.title
        font.weight: Font.DemiBold
    }

    Column {
        id: inside

        width: root.width
        spacing: 2
    }
}
