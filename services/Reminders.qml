pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "reminders.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.widgets
    readonly property bool switchedOn: Config.loaded && (root.cfg?.enabled ?? false) && (root.cfg?.reminders ?? false)
    property var watchers: []
    readonly property bool wanted: root.switchedOn && root.watchers.length > 0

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

    function clockOf(due: real, now: real): string {
        return Logic.clockOf(due, now);
    }

    function refresh(): void {
        root.now = Date.now() / 1000;
        const next = Logic.shown(root.known, root.now);
        const keys = next.map(row => row.key);
        for (let i = root.rows.count - 1; i >= 0; i--)
            if (!keys.includes(root.rows.get(i).key))
                root.rows.remove(i, 1);
        for (let i = 0; i < next.length; i++) {
            let found = i;
            while (found < root.rows.count && root.rows.get(found).key !== next[i].key)
                found++;
            if (found === root.rows.count) {
                root.rows.insert(i, next[i]);
                continue;
            }
            if (found !== i)
                root.rows.move(found, i, 1);
            for (const k of ["text", "kind"])
                if (root.rows.get(i)[k] !== next[i][k])
                    root.rows.setProperty(i, k, next[i][k]);
        }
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

    Timer {
        id: poller

        onTriggered: root.poll()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.wanted && root.known.length > 0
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
                poller.interval = 15 * 60000;
                poller.restart();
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
