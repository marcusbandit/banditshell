pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "reminders.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.widgets
    readonly property bool switchedOn: Config.loaded && (root.cfg?.enabled ?? false) && (root.cfg?.reminders ?? false)
    property var watchers: []
    readonly property bool watched: root.switchedOn && root.watchers.length > 0
    readonly property bool wanted: root.watched && !away.isIdle

    property string state: "unknown"
    readonly property bool ready: root.state === "ready"
    property int failures: 0
    property var known: []
    property real now: Date.now() / 1000

    readonly property ListModel rows: ListModel {}

    function watch(who: var, on: bool): void {
        const had = root.watchers.includes(who);
        if (on && !had)
            root.watchers = root.watchers.concat([who]);
        else if (!on && had)
            root.watchers = root.watchers.filter(w => w !== who);
    }

    function countdown(due: real, now: real): string {
        return Logic.countdown(due - now);
    }

    function at(due: real, now: real): string {
        return Logic.at(due, now);
    }

    function refresh(): void {
        root.now = Date.now() / 1000;
        const next = Logic.shown(root.known, root.now);
        let same = next.length === root.rows.count;
        for (let i = 0; same && i < next.length; i++)
            same = root.rows.get(i).key === next[i].key && root.rows.get(i).text === next[i].text;
        if (same)
            return;
        root.rows.clear();
        for (const row of next)
            root.rows.append(row);
    }

    function poll(): void {
        if (!root.wanted || fetcher.running)
            return;
        fetcher.running = true;
    }

    function schedule(): void {
        if (!root.wanted)
            return;
        poller.interval = Logic.nextPoll(root.failures);
        poller.restart();
    }

    function start(): void {
        if (!root.wanted) {
            poller.stop();
            return;
        }
        root.poll();
    }

    Component.onCompleted: root.start()
    onWantedChanged: root.start()

    IdleMonitor {
        id: away

        timeout: 300
        respectInhibitors: false
    }

    Timer {
        id: poller

        onTriggered: root.poll()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.watched && root.known.length > 0
        onTriggered: root.refresh()
    }

    Process {
        id: fetcher

        command: ["python3", "-I", `${Quickshell.shellDir}/scripts/reminders.py`]
        stdout: StdioCollector {
            id: fetched
        }
        onExited: code => {
            if (code === 3) {
                root.state = "missing";
                root.failures = Math.max(root.failures, 4);
                root.schedule();
                return;
            }
            const fresh = code === 0 ? Logic.parse(fetched.text) : null;
            if (!fresh) {
                root.failures++;
                root.schedule();
                return;
            }
            root.failures = 0;
            root.state = "ready";
            root.known = Logic.merge(root.known, fresh, Date.now() / 1000);
            root.refresh();
            root.schedule();
        }
    }
}
