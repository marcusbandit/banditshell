pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "action-runs.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.widgets
    readonly property bool switchedOn: Config.loaded && (root.cfg?.enabled ?? false) && (root.cfg?.actionRuns ?? false)
    property var watchers: []
    readonly property bool wanted: root.switchedOn && root.watchers.length > 0 && !away.isIdle
    readonly property var configured: Logic.repoList(root.cfg?.actionRepos ?? [])
    readonly property int discoverCount: 5
    property var discovered: []
    property real discoveredAt: 0
    readonly property var repos: root.configured.length > 0 ? root.configured : root.discovered
    readonly property string script: `${Quickshell.shellDir}/scripts/action-runs.sh`

    property string state: "unknown"
    readonly property bool ready: root.state === "ready"
    property int failures: 0
    property var snapshot: null
    property var tables: ({})
    property var tried: ({})
    property var seen: ({})
    property int active: 0

    readonly property ListModel rows: ListModel {}

    function watch(who: var, on: bool): void {
        const had = root.watchers.includes(who);
        if (on && !had)
            root.watchers = root.watchers.concat([who]);
        else if (!on && had)
            root.watchers = root.watchers.filter(w => w !== who);
    }

    function left(row: var): string {
        return Logic.left(row);
    }

    function soon(lane: var): string {
        return Logic.soon(lane);
    }

    function lanes(text: string): var {
        try {
            const list = JSON.parse(text || "[]");
            return Array.isArray(list) ? list : [];
        } catch (e) {
            return [];
        }
    }

    function apply(next: var): void {
        const ids = [];
        for (let i = 0; i < root.rows.count; i++)
            ids.push(root.rows.get(i).id);
        const byId = Object.create(null);
        for (const r of next)
            byId[r.id] = r;
        for (const s of Logic.edits(ids, next.map(r => r.id))) {
            if (s.op === "remove")
                root.rows.remove(s.at, 1);
            else if (s.op === "move")
                root.rows.move(s.from, s.to, 1);
            else
                root.rows.insert(s.at, byId[s.id]);
        }
        for (let i = 0; i < next.length; i++) {
            const want = next[i];
            const have = root.rows.get(i);
            for (const k in want)
                if (have[k] !== want[k])
                    root.rows.setProperty(i, k, want[k]);
        }
        root.active = Logic.counts(next).active;
    }

    function refresh(): void {
        root.apply(Logic.rows(root.snapshot, root.tables, root.seen, Date.now() / 1000));
    }

    function learn(): void {
        if (historian.running || !root.wanted)
            return;
        const next = Logic.wanted(root.snapshot, root.tables, root.tried, Date.now() / 1000)[0];
        if (!next)
            return;
        root.tried = Object.assign({}, root.tried, {
            [next.key]: Date.now() / 1000
        });
        historian.command = [root.script, "history", next.repo, String(next.workflow)];
        historian.running = true;
    }

    function poll(): void {
        if (!root.wanted || lister.running || finder.running)
            return;
        if (root.configured.length === 0 && (root.discovered.length === 0 || Date.now() - root.discoveredAt > 15 * 60000)) {
            finder.command = [root.script, "repos", String(root.discoverCount)];
            finder.running = true;
            return;
        }
        if (root.repos.length === 0) {
            root.state = "ready";
            root.schedule();
            return;
        }
        lister.command = [root.script, "runs", ...root.repos];
        lister.running = true;
    }

    function schedule(): void {
        if (!root.wanted)
            return;
        ticker.interval = Logic.nextPoll(root.rows.count, root.failures, root.active);
        ticker.restart();
    }

    function signedOut(code: int): bool {
        if (code === 3)
            root.state = "missing";
        else if (code === 4)
            root.state = "signedout";
        else
            return false;
        root.failures = Math.max(root.failures, 4);
        root.schedule();
        return true;
    }

    function start(): void {
        if (!root.wanted) {
            ticker.stop();
            return;
        }
        root.poll();
    }

    Component.onCompleted: root.start()
    onWantedChanged: root.start()
    onConfiguredChanged: {
        root.snapshot = null;
        root.refresh();
        root.poll();
    }

    IdleMonitor {
        id: away

        timeout: 300
        respectInhibitors: false
    }

    Timer {
        id: ticker

        onTriggered: root.poll()
    }

    Process {
        id: finder

        stdout: StdioCollector {
            id: found
        }
        onExited: code => {
            if (root.signedOut(code))
                return;
            if (code !== 0) {
                root.failures++;
                root.schedule();
                return;
            }
            root.discovered = Logic.repoList(found.text);
            root.discoveredAt = Date.now();
            root.poll();
        }
    }

    Process {
        id: lister

        stdout: StdioCollector {
            id: listed
        }
        onExited: code => {
            if (root.signedOut(code))
                return;
            const next = code === 0 ? Logic.parse(listed.text) : null;
            if (!next) {
                root.failures++;
                root.schedule();
                return;
            }
            const now = Date.now() / 1000;
            root.failures = 0;
            root.state = "ready";
            root.snapshot = next;
            root.refresh();
            root.seen = Logic.remember(root.seen, next, now);
            root.learn();
            root.schedule();
        }
    }

    Process {
        id: historian

        stdout: StdioCollector {
            id: learned
        }
        onExited: code => {
            const got = code === 0 ? Logic.parseHistory(learned.text) : null;
            if (got) {
                root.tables = Object.assign({}, root.tables, {
                    [got.key]: {
                        at: Date.now() / 1000,
                        jobs: got.jobs
                    }
                });
                store.save(JSON.stringify({
                    tables: root.tables
                }));
                root.refresh();
            }
            root.learn();
        }
    }

    PrivateFile {
        id: store

        path: `${Config.stateDir}/action-runs.json`
        onLoaded: text => {
            try {
                const kept = JSON.parse(text);
                if (kept && kept.tables && typeof kept.tables === "object")
                    root.tables = Object.assign({}, kept.tables, root.tables);
            } catch (e) {}
            root.refresh();
        }
    }
}
