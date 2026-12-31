pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import "backdrop-reach.js" as Reach

GlassSource {
    id: root

    required property string output
    property point screenOrigin: Qt.point(0, 0)
    property bool live: false
    readonly property var host: root.QsWindow.window ?? null
    readonly property bool capturing: root.live || Backdrops.holds(root)

    onHostChanged: root.host ? Backdrops.offer(root.host, root) : Backdrops.withdraw(root)
    Component.onCompleted: Backdrops.offer(root.host, root)
    Component.onDestruction: Backdrops.withdraw(root)
    property bool active: true
    property rect region: Qt.rect(0, 0, 0, 0)
    property rect clear: Qt.rect(0, 0, 0, 0)
    property real reach: root.frostBlur * 3

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === root.output) ?? null
    readonly property int workspace: root.monitor?.activeWorkspace?.id ?? Hypr.activeOn(root.output)
    readonly property string special: Hypr.specialOn(root.output)

    function rank(client: var): int {
        if (client?.workspace?.name === root.special && root.special !== "")
            return 2;
        return client?.lastIpcObject?.floating ? 1 : 0;
    }

    source: root.active && Wallpaper.enabled ? Wallpaper.faceOf(Wallpaper.shownOn(root.output)) : ""
    focusPoint: Wallpaper.focusOn(root.output, Wallpaper.shownOn(root.output))

    onCapturingChanged: if (root.capturing)
        Hyprland.refreshToplevels()

    signal stale

    IdleMonitor {
        id: rest

        enabled: root.active
        timeout: 60
        respectInhibitors: true

        onIsIdleChanged: if (!rest.isIdle)
            root.stale()
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.active && !root.capturing && !rest.isIdle
        onTriggered: root.stale()
    }

    Repeater {
        model: Hyprland.toplevels

        ScreencopyView {
            id: view

            required property var modelData

            readonly property var info: view.modelData.lastIpcObject ?? null
            readonly property real atX: (view.info?.at?.[0] ?? 0) - root.screenOrigin.x
            readonly property real atY: (view.info?.at?.[1] ?? 0) - root.screenOrigin.y
            readonly property real across: view.info?.size?.[0] ?? 0
            readonly property real down: view.info?.size?.[1] ?? 0
            readonly property bool here: {
                const w = view.modelData.workspace;
                if (!w || !view.info?.mapped || view.info?.hidden)
                    return false;
                return w.id === root.workspace || (root.special !== "" && w.name === root.special);
            }
            readonly property bool wanted: root.active && view.here && Reach.reaches(view.atX, view.atY, view.across, view.down, root.region, root.clear, root.reach, root.capturing)
            readonly property string title: view.modelData.title ?? ""
            readonly property bool focused: Hyprland.activeToplevel === view.modelData
            property bool born: false
            property bool reopening: false
            property int misses: 0
            readonly property bool missing: view.wanted && !view.hasContent

            function retake(): void {
                settling.stop();
                ceiling.stop();
                if (view.captureSource && !view.live)
                    view.captureFrame();
            }

            function settle(wait: int): void {
                if (!view.born)
                    return;
                settling.interval = wait;
                settling.restart();
                if (!ceiling.running)
                    ceiling.start();
            }

            x: view.atX
            y: view.atY
            z: root.rank(view.modelData)
            width: view.across
            height: view.down
            visible: view.wanted
            captureSource: view.wanted && !view.reopening ? (view.modelData.wayland ?? null) : null
            live: root.capturing
            paintCursor: false

            onHasContentChanged: if (view.hasContent)
                view.misses = 0
            onLiveChanged: view.misses = 0

            Rectangle {
                anchors.fill: parent
                visible: !view.hasContent
                color: Appearance.colour.surfaceSolid
            }

            Timer {
                interval: Reach.retryAfter(view.misses)
                running: view.missing
                repeat: true
                onTriggered: {
                    view.misses++;
                    view.reopening = true;
                    view.reopening = false;
                }
            }

            onWidthChanged: view.settle(120)
            onHeightChanged: view.settle(120)
            onFocusedChanged: view.settle(120)
            onTitleChanged: view.settle(1000)
            Component.onCompleted: view.born = true

            Timer {
                id: settling

                interval: 120
                onTriggered: view.retake()
            }

            Timer {
                id: ceiling

                interval: 15000
                onTriggered: view.retake()
            }

            Connections {
                target: root

                function onStale(): void {
                    view.retake();
                }
            }
        }
    }
}
