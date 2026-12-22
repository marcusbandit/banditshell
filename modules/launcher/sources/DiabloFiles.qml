pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Flow {
    id: root

    property var files: []
    property real room: 0

    readonly property var pictures: root.files.filter(f => Logic.isImage(f.type))
    readonly property bool single: root.pictures.length === 1
    readonly property real tile: Math.round(Appearance.sizes.launcherIcon * 2.6)
    readonly property real used: root.childrenRect.width

    signal opened(var file)

    width: root.room
    visible: root.files.length > 0
    spacing: Appearance.padding.small

    Repeater {
        model: root.files

        delegate: Item {
            id: shown

            required property var modelData
            readonly property bool picture: Logic.isImage(shown.modelData.type)
            readonly property string path: Diablo.pathOf(shown.modelData)

            width: shown.picture ? (root.single ? Math.min(root.room, root.tile * 3.4) : root.tile * 1.4) : Math.min(root.room, chip.implicitWidth)
            height: shown.picture ? (root.single ? Math.round(shown.width * 0.75) : root.tile * 1.4) : chip.height

            Component.onCompleted: Diablo.wantFile(shown.modelData)

            SquircleRect {
                anchors.fill: parent
                visible: shown.picture
                radius: Appearance.rounding.normal
                color: Appearance.colour.fill
            }

            SquircleImage {
                anchors.fill: parent
                visible: shown.picture && shown.path !== ""
                source: shown.picture ? Diablo.sourceOf(shown.modelData) : ""
                radius: Appearance.rounding.normal
            }

            Button {
                id: chip

                visible: !shown.picture
                width: Math.min(root.room, implicitWidth)
                icon: "description"
                text: shown.modelData.name
                size: 0
                onClicked: if (shown.path)
                    Quickshell.execDetached(["xdg-open", shown.path])
            }

            MouseArea {
                Accessible.role: Accessible.Button
                Accessible.name: shown.modelData.name || "Picture"
                Accessible.onPressAction: if (shown.picture)
                    root.opened(shown.modelData)

                anchors.fill: parent
                visible: shown.picture
                cursorShape: Qt.PointingHandCursor
                onClicked: root.opened(shown.modelData)
            }
        }
    }
}
