pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property string screen

    readonly property int block: Appearance.sizes.workspaceBlock
    readonly property int step: block + Appearance.sizes.workspaceBlockGap

    readonly property int perRow: Math.max(1, Math.floor((root.width + Appearance.sizes.workspaceBlockGap) / root.step))

    property int hovered: -1

    implicitHeight: layout.total

    WorkspaceModel {
        id: layout

        screen: root.screen
        base: root.block

        pitch: root.step
        perRow: root.perRow
        gap: Appearance.sizes.workspaceBlockGap * 2
    }

    Repeater {
        model: layout.count

        delegate: Item {
            id: slotItem

            required property int index
            readonly property var info: layout.slots[index] ?? ({
                    id: layout.idAt(index),
                    windows: [],
                    marks: []
                })
            readonly property var geom: layout.at(index)

            readonly property bool isActive: layout.active === slotItem.info.id
            readonly property bool isOccupied: slotItem.info.windows.length > 0

            Accessible.role: Accessible.PageTab
            Accessible.name: `Workspace ${slotItem.info.id}`
            Accessible.selectable: true
            Accessible.selected: slotItem.isActive
            Accessible.onPressAction: if (slotItem.enabled)
                Hypr.switchTo(slotItem.info.id)

            y: slotItem.geom.y
            width: root.width
            height: slotItem.geom.h

            MouseArea {
                anchors.fill: parent
                anchors.topMargin: -layout.stride / 2
                anchors.bottomMargin: -layout.stride / 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hovered = slotItem.index
                onExited: if (root.hovered === slotItem.index)
                    root.hovered = -1
                onClicked: Hypr.switchTo(slotItem.info.id)
            }

            SquircleRect {
                visible: !slotItem.isOccupied
                x: 0
                y: (root.block - root.block / 2) / 2
                width: root.block / 2
                height: root.block / 2
                radius: 0
                color: emptyTone.value

                FollowColour {
                    id: emptyTone

                    target: slotItem.isActive ? Appearance.colour.chosen : Appearance.colour.fillStrong
                    speed: Appearance.animation.revealSpeed
                }
            }

            Repeater {
                model: ScriptModel {
                    values: slotItem.info.marks
                }

                delegate: SquircleRect {
                    id: cell

                    required property var modelData
                    required property int index
                    readonly property bool focused: Hypr.isFocused(cell.modelData.client)

                    Accessible.role: Accessible.Button
                    Accessible.name: cell.modelData.client?.title || cell.modelData.client?.lastIpcObject?.title || Apps.nameFor(Hypr.classOf(cell.modelData.client))
                    Accessible.selected: cell.focused
                    Accessible.onPressAction: if (cell.enabled)
                        Hypr.focusClient(cell.modelData.client)

                    x: (cell.modelData.col ?? cell.index) * root.step
                    y: (cell.modelData.row ?? 0) * root.step
                    width: root.block
                    height: root.block
                    radius: 0

                    color: cellTone.value

                    FollowColour {
                        id: cellTone

                        target: cell.focused ? Appearance.colour.chosen : slotItem.isActive || mouse.containsMouse ? Appearance.colour.textDim : Appearance.colour.textFaint
                        speed: Appearance.animation.revealSpeed
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.hovered = slotItem.index
                        onExited: if (root.hovered === slotItem.index)
                            root.hovered = -1
                        onClicked: Hypr.focusClient(cell.modelData.client)
                    }
                }
            }

        }
    }
}
