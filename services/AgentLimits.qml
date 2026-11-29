pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "agent-limits.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.agentLimits
    readonly property var enabledIds: Logic.enabledProviders(root.cfg)
    readonly property bool anyEnabled: root.enabledIds.length > 0
    readonly property bool sidebarWanted: root.anyEnabled && (root.cfg?.sidebar ?? true)
    readonly property bool widgetWanted: root.anyEnabled && (Config.values.widgets?.enabled ?? false) && (Config.values.widgets?.limits ?? false)
    readonly property bool shown: root.sidebarWanted || root.widgetWanted
    readonly property bool wanted: root.shown && !away.isIdle

    readonly property string path: `${Config.stateDir}/agent-limits.json`

    property var readings: []
    readonly property var providers: Logic.pickReadings(root.readings, root.enabledIds)
    property double fetchedAt: 0
    property var tried: ({})
    property bool restored: false
    readonly property bool settled: root.restored && Config.loaded
    property double nowMs: Date.now()
    readonly property bool loading: reader.running
    readonly property var compact: Logic.compactEntries(root.providers)
    readonly property bool ready: root.compact.length > 0

    function colorFor(id: string): color {
        if (id === "claude")
            return Appearance.colour.providerClaude;
        if (id === "antigravity")
            return Appearance.colour.providerAntigravity;
        return Appearance.colour.text;
    }

    function barHeight(rail: bool): real {
        return Logic.barHeight(root.cfg?.size ?? "tall", rail);
    }

    function remainingPercent(usedPercent: real): int {
        return Logic.remainingPercent(usedPercent);
    }

    function remainingFraction(usedPercent: real): real {
        return Logic.remainingFraction(usedPercent);
    }

    function paceFraction(resetsAt: string, durationMins: int): real {
        return Logic.paceFraction(resetsAt, durationMins, root.nowMs);
    }

    function paceNote(share: real, pace: real, durationMins: int): var {
        return Logic.paceNote(share, pace, durationMins);
    }

    function formatReset(resetsAt: string): string {
        return Logic.formatReset(resetsAt, root.nowMs);
    }

    function refresh(): void {
        root.fetch(root.enabledIds.slice());
    }

    function fetch(list: var): void {
        if (list.length === 0 || !root.settled || reader.running)
            return;
        root.tried = Logic.markTried(root.tried, list, Date.now());
        root.keep();
        reader.requestedIds = list;
        reader.command = ["python3", Quickshell.shellPath("scripts/agent-limits.py"), "--providers", list.join(",")];
        reader.running = true;
    }

    function keepFresh(): void {
        if (root.wanted)
            root.fetch(Logic.dueProviders(root.enabledIds, root.tried, Date.now(), root.cfg));
    }

    function keep(): void {
        store.setText(JSON.stringify({
            tried: root.tried,
            fetchedAt: root.fetchedAt,
            providers: root.readings
        }));
    }

    onEnabledIdsChanged: root.keepFresh()
    onWantedChanged: root.keepFresh()
    onSettledChanged: root.keepFresh()

    IdleMonitor {
        id: away

        timeout: 60
        respectInhibitors: true
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.shown
        onTriggered: {
            root.nowMs = Date.now();
            root.keepFresh();
        }
    }

    Process {
        id: reader

        property var requestedIds: []

        stdout: StdioCollector {
            onStreamFinished: {
                const incoming = Logic.parseOutput(text);
                const now = Date.now();
                root.readings = Logic.keepReadings(root.readings, incoming, now);
                if (incoming.some(Logic.hasData))
                    root.fetchedAt = now;
                root.nowMs = now;
                root.keep();
            }
        }
    }

    FileView {
        id: store

        path: root.path
        printErrors: false

        onLoaded: {
            const kept = Logic.readStore(store.text());
            root.tried = kept.tried;
            root.fetchedAt = kept.fetchedAt;
            root.readings = kept.providers;
            root.restored = true;
            root.keepFresh();
        }
        onLoadFailed: {
            root.restored = true;
            root.keepFresh();
        }
    }
}
