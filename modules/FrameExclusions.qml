pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

Scope {
    id: root

    required property ShellScreen screen

    readonly property string screenName: root.screen?.name ?? ""

    readonly property var win: Shell.forScreen(root.screenName)

    readonly property bool floating: StreamState.floats(root.screenName)

    readonly property int keyboard: root.win?.keyboard?.open && Tablet.docked && !root.floating ? root.win.keyboard.item.reserveHeight : 0

    readonly property bool bare: Appearance.bare || root.floating
    readonly property var reserve: ({
            top: StreamState.shows(root.screenName) ? StreamState.reserve : root.bare ? 0 : Appearance.sizes.border,
            right: root.bare ? 0 : Appearance.sizes.border,
            bottom: root.bare ? root.keyboard : Math.max(Appearance.sizes.border, root.keyboard),
            left: root.bare ? 0 : Appearance.sizes.border + (SidebarState.visibleOn(root.screenName) ? Appearance.sizes.sidebarReserve : 0)
        })

    readonly property bool inHyprland: Config.loaded && Config.values.edge.reserveInHyprland === true && Hypr.lua && HyprConfig.ready && HyprConfig.monitorEntry(root.screenName) !== null
    property bool reserved: false

    readonly property string reserveCall: {
        const r = root.inHyprland ? root.reserve : null;
        return `hl.monitor({ output = ${JSON.stringify(root.screenName)}, reserved = { top = ${r?.top ?? 0}, right = ${r?.right ?? 0}, bottom = ${r?.bottom ?? 0}, left = ${r?.left ?? 0} } })`;
    }

    function sendReserve(): void {
        if (!root.screenName || !root.inHyprland && !root.reserved)
            return;
        root.reserved = root.inHyprland;
        Quickshell.execDetached(["hyprctl", "eval", root.reserveCall]);
    }

    onReserveCallChanged: root.sendReserve()
    Component.onCompleted: root.sendReserve()
    Component.onDestruction: if (root.reserved)
        Quickshell.execDetached(["hyprctl", "eval", `hl.monitor({ output = ${JSON.stringify(root.screenName)}, reserved = 0 })`])

    Connections {
        target: Hypr

        function onConfigReloaded(): void {
            if (root.inHyprland) {
                root.reserved = false;
                root.sendReserve();
            }
        }
    }

    Variants {
        model: Config.loaded && !root.inHyprland ? ["top", "right", "bottom", "left"] : []

        PanelWindow {
            id: edge

            required property string modelData
            readonly property bool horizontal: modelData === "top" || modelData === "bottom"
            readonly property int size: root.reserve[modelData]

            screen: root.screen
            color: "transparent"

            anchors {
                top: edge.horizontal ? edge.modelData === "top" : true
                bottom: edge.horizontal ? edge.modelData === "bottom" : true
                left: edge.horizontal ? true : edge.modelData === "left"
                right: edge.horizontal ? true : edge.modelData === "right"
            }

            implicitWidth: edge.size
            implicitHeight: edge.size
            exclusiveZone: edge.size

            mask: Region {
                width: 0
                height: 0
            }
        }
    }
}
