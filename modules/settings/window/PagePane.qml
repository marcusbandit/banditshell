import QtQuick
import qs.config
import qs.modules.settings

SettingsTile {
    id: root

    property real pad: 20
    default property alias content: inside.data

    width: parent ? parent.width : 0
    implicitHeight: inside.childrenRect.height + root.pad * 2
    height: implicitHeight
    color: Appearance.colour.fill
    rim: root.joinedTop || root.joinedBottom ? 0 : 0.7

    Item {
        id: inside

        x: root.pad
        y: root.pad
        width: root.width - root.pad * 2
        height: root.height - root.pad * 2
    }
}
