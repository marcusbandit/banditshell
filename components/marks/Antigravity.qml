import QtQuick
import qs.config

Item {
    id: root

    property real size: Appearance.font.iconSize

    implicitWidth: root.size
    implicitHeight: root.size

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("antigravity.png")
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }
}
