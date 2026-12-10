pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "diablo.js" as Logic

Singleton {
    id: root

    readonly property string configPath: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/diablo/config.toml`
    readonly property string script: `${Quickshell.shellDir}/scripts/assistant-request.sh`
    readonly property string localScript: `${Quickshell.shellDir}/scripts/diablo-local.sh`
    readonly property string snapshotPath: `${Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`}/diablo/offline.json`

    property var hub: ({
            url: "",
            token: "",
            local: false
        })
    readonly property bool online: !!root.hub.url && !!root.hub.token
    readonly property bool ready: root.online || root.hub.local
    readonly property string face: Logic.faceUrl(root.hub.url)

    property var history: []
    property var local: []
    readonly property var messages: Logic.merge(root.history, root.local)
    property bool loaded: false

    property bool waiting: false
    property string step: ""
    property real startedAt: 0
    property string error: ""
    property string leftover: ""
    property int status: 0
    property int generation: 0
    property int watchers: 0
    property string said: ""
    property string partial: ""
    property bool viaLocal: false
    property real offlineUntil: 0
    property bool away: false
    readonly property bool offline: root.away || !root.online && root.hub.local
    property var snapshot: ({
            made: 0,
            facts: 0
        })
    property string draft: ""
    property string addressed: "Diablo"

    function send(text: string): void {
        const said = String(text || "").trim();
        if (!said || !root.ready || root.waiting)
            return;
        root.generation += 1;
        root.error = "";
        root.leftover = "";
        root.status = 0;
        root.step = "";
        root.local = root.local.concat([
            {
                id: "",
                mine: true,
                text: said,
                name: "",
                at: Date.now()
            }
        ]);
        root.waiting = true;
        root.startedAt = Date.now();
        root.said = said;
        root.partial = "";
        root.viaLocal = false;
        if (!root.online || (root.hub.local && Date.now() < root.offlineUntil)) {
            root.away = root.online;
            root.askLocal();
            return;
        }
        const request = Logic.chatRequest(root.hub.url, said, `banditshell-${Date.now()}`, root.addressed);
        const run = talking.createObject(root, {
            generation: root.generation,
            body: request.body,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, request.url, "X-Diablo-Token: ", "stream", "Content-Type: application/json"]
        });
        run.running = true;
    }

    function askLocal(): void {
        root.generation += 1;
        root.viaLocal = true;
        root.status = 0;
        root.error = "";
        root.leftover = "";
        root.partial = "";
        root.step = "offline";
        const run = talking.createObject(root, {
            generation: root.generation,
            body: root.said,
            command: [root.localScript]
        });
        run.running = true;
    }

    function take(line: string, generation: int): void {
        if (generation !== root.generation || !root.waiting)
            return;
        const got = Logic.readLine(line);
        if (got.status)
            root.status = got.status;
        if (got.other)
            root.leftover += `${got.other}\n`;
        if (got.step)
            root.step = got.step;
        if (got.step && got.step !== "thinking" && root.viaLocal)
            root.partial = "";
        if (got.error)
            root.error = got.error;
        if (got.delta)
            root.partial += got.delta;
        if (got.reply)
            root.answered(got.reply);
        if (got.finished && !root.error && root.partial.trim())
            root.answered({
                id: "",
                asked: "",
                text: root.partial,
                persona: ""
            });
    }

    function answered(reply: var): void {
        const sent = root.local.slice();
        const last = sent.length - 1;
        if (last >= 0 && sent[last].mine && !sent[last].id)
            sent[last] = Object.assign({}, sent[last], {
                id: reply.asked
            });
        root.local = sent.concat([
            {
                id: reply.id,
                mine: false,
                text: reply.text.trim(),
                name: Logic.nameOf(reply.persona),
                at: Date.now(),
                offline: root.viaLocal
            }
        ]);
        root.waiting = false;
        if (!root.viaLocal)
            root.refresh();
        if (root.watchers <= 0)
            root.notify(Logic.nameOf(reply.persona), reply.text);
    }

    function ended(generation: int): void {
        if (generation !== root.generation || !root.waiting)
            return;
        if (!root.viaLocal && Logic.fallsBack(root.status, root.error, root.hub.local)) {
            root.offlineUntil = Date.now() + 60000;
            root.away = true;
            root.askLocal();
            return;
        }
        root.waiting = false;
        if (!root.error)
            root.error = root.viaLocal && !root.status ? "Diablo did not answer offline either" : Logic.failure(root.status, root.leftover);
    }

    function refresh(): void {
        if (!root.online || historyRun.running)
            return;
        historyRun.environment = {
            BANDITSHELL_ASSISTANT_KEY: root.hub.token
        };
        historyRun.command = [root.script, Logic.historyUrl(root.hub.url, 30), "X-Diablo-Token: ", "get"];
        historyRun.running = true;
    }

    function tookHistory(text: string): void {
        const got = Logic.splitStatus(text);
        if (got.status !== 200)
            return;
        root.offlineUntil = 0;
        if (root.away)
            syncRun.running = true;
        root.away = false;
        const next = Logic.readHistory(got.body);
        if (JSON.stringify(next) !== JSON.stringify(root.history))
            root.history = next;
        root.local = root.local.filter(m => !m.id || !root.history.some(h => h.id === m.id));
        root.loaded = true;
    }

    function watch(): void {
        root.watchers += 1;
        if (!root.online)
            root.loaded = true;
        root.refresh();
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
    }

    function notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "banditshell", "-i", "forum", title, body.slice(0, 200)]);
    }

    FileView {
        path: root.configPath
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.hub = Logic.readConfig(text())
        onLoadFailed: root.hub = {
            url: "",
            token: "",
            local: false
        }
    }

    Timer {
        interval: 4000
        repeat: true
        running: root.watchers > 0 && root.online && !root.waiting
        onTriggered: root.refresh()
    }

    FileView {
        path: root.snapshotPath
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.snapshot = Logic.readSnapshot(text())
        onLoadFailed: root.snapshot = Logic.readSnapshot("")
    }

    Timer {
        interval: 15 * 60000
        repeat: true
        triggeredOnStart: true
        running: root.online && !root.away
        onTriggered: syncRun.running = true
    }

    Process {
        id: syncRun

        command: [root.localScript, "--sync"]
    }

    Process {
        id: historyRun

        stdout: StdioCollector {
            onStreamFinished: root.tookHistory(text)
        }
    }

    Component {
        id: talking

        Process {
            id: run

            property int generation: 0
            property string body: ""

            stdinEnabled: true

            onStarted: {
                run.write(run.body);
                run.stdinEnabled = false;
            }

            stdout: SplitParser {
                onRead: line => root.take(line, run.generation)
            }

            onExited: root.ended(run.generation)

            onRunningChanged: if (!run.running)
                run.destroy(2000)
        }
    }
}
