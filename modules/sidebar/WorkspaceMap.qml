pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property string screen

    readonly property int bar: Appearance.sizes.workspaceMapBar
    readonly property int pitch: bar + Appearance.sizes.workspaceMapGap
    readonly property real span: width - Appearance.sizes.band

    readonly property real floor: Appearance.sizes.workspaceEmptyReach

    property int hovered: -1

    implicitHeight: layout.total

    function reachOf(client: var, hovered: bool): real {
        const w = client?.lastIpcObject?.size?.[0] ?? 0;
        const screen = root.Screen.width || 1;
        const f = Math.max(root.floor, Math.min(1, w / screen)) + (hovered ? Appearance.sizes.workspaceHover : 0);
        return Math.round(root.span * f);
    }

    WorkspaceModel {
        id: layout

        screen: root.screen
        base: root.bar
        pitch: root.pitch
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
                width: Math.round(root.span * root.floor)
                height: root.bar
                pill: "object"
                topLeftRadius: 0
                bottomLeftRadius: 0
                color: emptyTone.value

                FollowColour {
                    id: emptyTone

                    target: slotItem.isActive ? Appearance.colour.chosen : Appearance.colour.fillStrong
                    speed: Appearance.animation.revealSpeed
                }
            }

            Repeater {
                model: ScriptModel {
                    values: slotItem.info.windows
                }

                delegate: SquircleRect {
                    id: windowBar

                    required property var modelData
                    required property int index
                    readonly property bool focused: Hypr.isFocused(modelData)

                    Accessible.role: Accessible.Button
                    Accessible.name: windowBar.modelData?.title || windowBar.modelData?.lastIpcObject?.title || Apps.nameFor(Hypr.classOf(windowBar.modelData))
                    Accessible.selected: windowBar.focused
                    Accessible.onPressAction: if (windowBar.enabled)
                        Hypr.focusClient(windowBar.modelData)

                    x: 0
                    y: index * root.pitch
                    width: reach.value
                    height: root.bar

                    pill: "object"
                    topLeftRadius: 0
                    bottomLeftRadius: 0

                    color: barTone.value

                    Follow {
                        id: reach

                        target: root.reachOf(windowBar.modelData, root.hovered === slotItem.index)
                        speed: Appearance.animation.trackSpeed
                        startsAtTarget: true
                    }

                    FollowColour {
                        id: barTone

                        target: windowBar.focused ? Appearance.colour.chosen : slotItem.isActive || mouse.containsMouse ? Appearance.colour.textDim : Appearance.colour.textFaint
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
                        onClicked: Hypr.focusClient(windowBar.modelData)
                    }
                }
            }

        }
    }
}
