pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "frame-reserve.js" as FrameReserve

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

    readonly property bool wanted: Config.loaded && Config.values.edge.reserveInHyprland === true && Hypr.lua
    property bool ruleKnown: false
    readonly property bool inHyprland: root.wanted && root.ruleKnown && !root.failed && root.screenName !== ""
    property bool reserved: false
    property bool failed: false

    readonly property string reserveCall: FrameReserve.call(root.screenName, root.inHyprland ? root.reserve : null)

    function checkRule(): void {
        if (HyprConfig.ready)
            root.ruleKnown = HyprConfig.monitorEntry(root.screenName) !== null;
    }

    function sendReserve(): void {
        if (!root.screenName || !root.inHyprland && !root.reserved)
            return;
        sender.running = false;
        sender.command = ["hyprctl", "eval", root.reserveCall];
        sender.on = root.inHyprland;
        sender.running = true;
    }

    onReserveCallChanged: root.sendReserve()
    onScreenNameChanged: root.checkRule()
    onWantedChanged: root.failed = false
    Component.onCompleted: {
        root.checkRule();
        resend.start();
    }
    Component.onDestruction: if (root.reserved && root.screenName)
        Quickshell.execDetached(["hyprctl", "eval", FrameReserve.call(root.screenName, null)])

    Connections {
        target: HyprConfig

        function onReadyChanged(): void {
            root.checkRule();
        }

        function onMonitorsChanged(): void {
            root.checkRule();
        }
    }

    Connections {
        target: Hypr

        function onConfigReloaded(): void {
            if (root.inHyprland)
                root.sendReserve();
        }
    }

    Timer {
        id: resend

        interval: 1500
        onTriggered: root.sendReserve()
    }

    Process {
        id: sender

        property bool on: false

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "ok") {
                    root.reserved = sender.on;
                } else if (sender.on) {
                    console.warn(`FrameExclusions: Hyprland did not take the reserve for ${root.screenName}: ${text.trim()}`);
                    root.failed = true;
                }
            }
        }
    }

    Variants {
        model: Config.loaded && !(root.wanted && (!HyprConfig.ready || root.inHyprland)) ? ["top", "right", "bottom", "left"] : []

        PanelWindow {
            id: edge

            required property string modelData
            readonly property bool horizontal: modelData === "top" || modelData === "bottom"
            readonly property int size: root.reserve[modelData]

            screen: root.screen
            visible: edge.size > 0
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
