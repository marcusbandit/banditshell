pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Flow {
    id: root

    readonly property real tile: Math.round(Appearance.sizes.launcherIcon * 3.4)

    signal opened(var tile)
    signal removed(var tile)

    visible: Diablo.tiles.length > 0
    spacing: Appearance.padding.small

    Repeater {
        model: ScriptModel {
            values: Diablo.tiles
            objectProp: "key"
        }

        delegate: Item {
            id: tile

            Accessible.role: Accessible.Button
            Accessible.name: tile.modelData.name || "Picture"
            Accessible.description: ({
                    failed: "Failed, press to try again",
                    big: "Too big",
                    empty: "Empty",
                    uploading: "Uploading"
                })[tile.modelData.state] ?? ""
            Accessible.onPressAction: tile.press()

            function press(): void {
                if (tile.modelData.state === "failed")
                    Diablo.again(tile.modelData.key);
                else if (tile.picture)
                    root.opened(tile.modelData);
            }

            required property var modelData
            readonly property bool picture: Logic.isImage(tile.modelData.type)
            readonly property bool wrong: ["failed", "big", "empty"].includes(tile.modelData.state)

            width: root.tile
            height: root.tile

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.normal
                cornerPower: 4.2
                color: Appearance.colour.fillStrong
                stroke: tile.wrong ? Appearance.colour.alarm : "transparent"
                strokeWidth: Appearance.stroke.line
            }

            SquircleImage {
                anchors.fill: parent
                visible: tile.picture
                opacity: tile.modelData.state === "ready" ? 1 : 0.45
                source: tile.picture ? Diablo.sourceOf(tile.modelData) : ""
                radius: Appearance.rounding.normal
                power: 4.2
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - Appearance.padding.small * 2
                visible: (!tile.picture || tile.wrong) && tile.modelData.state !== "uploading"
                spacing: Appearance.padding.hair

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: tile.wrong ? (tile.modelData.state === "failed" ? "refresh" : "error") : "description"
                    color: tile.wrong ? Appearance.colour.alarm : Appearance.colour.textDim
                }

                StyledText {
                    Accessible.ignored: true

                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.modelData.state === "big" ? "Too big" : tile.modelData.state === "empty" ? "Empty" : tile.modelData.name
                    elide: tile.wrong ? Text.ElideNone : Text.ElideMiddle
                    wrapMode: tile.wrong ? Text.Wrap : Text.NoWrap
                    font.pixelSize: Appearance.font.size.small
                    color: tile.wrong ? Appearance.colour.alarm : Appearance.colour.textDim
                }
            }

            DiabloDots {
                anchors.centerIn: parent
                visible: tile.modelData.state === "uploading"
                dot: 6
                colour: Appearance.colour.text
                running: visible
            }

            MouseArea {
                Accessible.ignored: true

                anchors.fill: parent
                cursorShape: tile.modelData.state === "failed" || tile.picture ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: tile.press()
            }

            SquircleRect {
                Accessible.role: Accessible.Button
                Accessible.name: tile.modelData.name ? `Remove ${tile.modelData.name}` : "Remove"
                Accessible.onPressAction: root.removed(tile.modelData)

                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Appearance.padding.hair
                width: Math.round(root.tile * 0.24)
                height: width
                pill: "object"
                color: closing.containsMouse ? Appearance.colour.surfaceSolid : Appearance.withAlpha(Appearance.colour.surfaceSolid, 0.8)

                Icon {
                    anchors.centerIn: parent
                    name: "close"
                    size: Math.round(root.tile * 0.16)
                    color: Appearance.colour.text
                }

                MouseArea {
                    id: closing

                    Accessible.ignored: true

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.removed(tile.modelData)
                }
            }
        }
    }
}
