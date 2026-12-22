import QtQuick
import qs.components
import qs.modules.settings

Item {
    id: root

    property bool island: false
    property real aspect: 16 / 9
    property color ink: "transparent"

    readonly property real wide: Math.min(root.width, root.height * root.aspect)

    SquircleRect {
        id: glass

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.wide
        height: Math.min(root.height, root.wide / root.aspect)
        anchors.verticalCenter: parent.verticalCenter
        radius: 8
        color: Qt.alpha(root.ink, 0.12)
        stroke: Qt.alpha(root.ink, 0.5)
        strokeWidth: 1.5

        SquircleRect {
            id: pop

            readonly property real inset: root.island ? 0 : 7

            x: root.island ? (parent.width - width) / 2 : parent.width - width - inset
            y: inset
            width: Math.min(parent.width * 0.42, 96)
            height: parent.height * 0.36
            topLeftRadius: root.island ? 0 : 6
            topRightRadius: root.island ? 0 : 6
            bottomLeftRadius: 6
            bottomRightRadius: 6
            color: root.ink

            SquircleRect {
                id: mark

                x: 7
                anchors.verticalCenter: parent.verticalCenter
                width: parent.height * 0.42
                height: width
                pill: "object"
                color: Qt.alpha(SettingsLook.inkOn(root.ink), 0.55)
            }

            Column {
                x: mark.x + mark.width + 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                SquircleRect {
                    width: (pop.width - parent.x) * 0.7
                    height: 4
                    pill: "place"
                    color: Qt.alpha(SettingsLook.inkOn(root.ink), 0.7)
                }

                SquircleRect {
                    width: (pop.width - parent.x) * 0.45
                    height: 4
                    pill: "place"
                    color: Qt.alpha(SettingsLook.inkOn(root.ink), 0.4)
                }
            }
        }
    }
}
