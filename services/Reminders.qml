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
    property var pending: null
    readonly property string home: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/diablo`
    property real now: Date.now() / 1000

    readonly property ListModel rows: ListModel {}

    function watch(who: var, on: bool): void {
        const had = root.watchers.includes(who);
        if (on && !had)
            root.watchers = root.watchers.concat([who]);
        else if (!on && had)
            root.watchers = root.watchers.filter(w => w !== who);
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

    function revive(): void {
        if (root.state === "missing")
            root.poll();
    }

    function poll(): void {
        if (!root.wanted || root.pending)
            return;
        const hub = Logic.endpoint(configFile.text(), envFile.text());
        if (!hub) {
            root.state = "missing";
            poller.interval = 15 * 60000;
            poller.restart();
            return;
        }
        const xhr = new XMLHttpRequest();
        root.pending = xhr;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.pending !== xhr)
                return;
            root.pending = null;
            guard.stop();
            root.answered(xhr.status === 200 ? Logic.parse(xhr.responseText) : null);
        };
        xhr.open("GET", hub.url);
        xhr.setRequestHeader("X-Diablo-Token", hub.token);
        guard.restart();
        xhr.send();
    }

    function answered(fresh: var): void {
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
        poller.interval = Logic.nextPoll(root.failures);
        poller.restart();
    }

    function start(): void {
        if (!root.wanted) {
            poller.stop();
            root.drop();
            return;
        }
        root.poll();
    }

    Component.onCompleted: root.start()
    onWantedChanged: root.start()

    Timer {
        id: poller

        onTriggered: {
            if (root.state === "missing" || root.failures > 0) {
                configFile.reload();
                envFile.reload();
            }
            root.poll();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.wanted && root.known.length > 0
        onTriggered: root.refresh()
    }

    Timer {
        id: guard

        interval: 5000
        onTriggered: {
            root.drop();
            root.failures++;
            root.schedule();
        }
    }

    FileView {
        id: configFile

        path: `${root.home}/config.toml`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.revive()
    }

    FileView {
        id: envFile

        path: `${root.home}/local.env`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.revive()
    }
}
