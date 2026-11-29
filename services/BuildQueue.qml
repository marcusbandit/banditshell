pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "build-queue.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.widgets
    readonly property bool wanted: Config.loaded && (root.cfg?.enabled ?? false) && (root.cfg?.buildQueue ?? false)
    readonly property string configured: root.cfg?.buildQueueUrl ?? ""
    property string discovered: ""
    readonly property string url: Logic.endpoint(root.configured, root.discovered, 8797)

    property int failures: 0
    property bool answered: false
    readonly property bool ready: root.answered && root.failures < 3
    property int building: 0
    property int waiting: 0
    property real emptyIn: 0
    property var pending: null

    readonly property ListModel rows: ListModel {}

    function duration(s: real): string {
        return Logic.duration(s);
    }

    function apply(next: var): void {
        const ids = [];
        for (let i = 0; i < root.rows.count; i++)
            ids.push(root.rows.get(i).id);
        const byId = Object.create(null);
        for (const r of next.rows)
            byId[r.id] = r;
        for (const s of Logic.steps(ids, next.rows.map(r => r.id))) {
            if (s.op === "remove")
                root.rows.remove(s.at, 1);
            else if (s.op === "move")
                root.rows.move(s.from, s.to, 1);
            else
                root.rows.insert(s.at, byId[s.id]);
        }
        for (let i = 0; i < next.rows.length; i++) {
            const want = next.rows[i];
            const have = root.rows.get(i);
            for (const k in want)
                if (have[k] !== want[k])
                    root.rows.setProperty(i, k, want[k]);
        }
        root.building = next.building;
        root.waiting = next.waiting;
        root.emptyIn = next.emptyIn;
    }

    function poll(): void {
        if (!root.wanted || root.pending)
            return;
        if (!root.url) {
            if (!root.configured && !finder.running)
                finder.running = true;
            return;
        }
        const xhr = new XMLHttpRequest();
        root.pending = xhr;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.pending !== xhr)
                return;
            root.pending = null;
            guard.stop();
            const next = xhr.status === 200 ? Logic.parse(xhr.responseText) : null;
            if (next) {
                root.failures = 0;
                root.answered = true;
                root.apply(next);
            } else {
                root.failures++;
            }
            root.schedule();
        };
        xhr.open("GET", root.url);
        guard.restart();
        xhr.send();
    }

    function drop(): void {
        guard.stop();
        const xhr = root.pending;
        root.pending = null;
        if (xhr)
            xhr.abort();
    }

    function schedule(): void {
        if (!root.wanted)
            return;
        ticker.interval = Logic.nextPoll(root.rows.count, root.failures);
        ticker.restart();
    }

    function start(): void {
        if (!root.wanted) {
            ticker.stop();
            root.drop();
            return;
        }
        root.poll();
    }

    Component.onCompleted: root.start()
    onWantedChanged: root.start()
    onUrlChanged: {
        root.drop();
        root.failures = 0;
        root.answered = false;
        root.poll();
    }

    Timer {
        id: guard

        interval: 3000
        onTriggered: {
            root.drop();
            root.failures++;
            root.schedule();
        }
    }

    Timer {
        id: ticker

        onTriggered: root.poll()
    }

    Process {
        id: finder

        command: ["tailscale", "ip", "-4"]
        stdout: StdioCollector {
            onStreamFinished: root.discovered = text
        }
        onExited: if (!root.url) {
            root.failures++;
            root.schedule();
        }
    }
}
