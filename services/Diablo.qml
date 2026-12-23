pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "diablo.js" as Logic
import "diablo-images.js" as Images

Singleton {
    id: root

    readonly property string configPath: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/diablo/config.toml`
    readonly property string script: `${Quickshell.shellDir}/scripts/assistant-request.sh`
    readonly property string localScript: `${Quickshell.shellDir}/scripts/diablo-local.sh`
    readonly property string pasteScript: `${Quickshell.shellDir}/scripts/diablo-paste.sh`
    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || `${Quickshell.env("HOME")}/.cache`}/banditshell/diablo`
    readonly property url windowFile: Qt.resolvedUrl("../modules/launcher/sources/DiabloWindow.qml")
    readonly property string snapshotPath: `${Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`}/diablo/offline.json`

    property var hub: ({
            url: "",
            token: "",
            local: false
        })
    readonly property bool online: !!root.hub.url && !!root.hub.token
    readonly property bool ready: root.online || root.hub.local
    readonly property string face: Logic.faceUrl(root.hub.url)

    property string host: ""

    FileView {
        id: hostFile

        path: "/proc/sys/kernel/hostname"
        printErrors: false
        onLoaded: root.host = Logic.shortHost(text())
    }

    property var history: []
    property var local: []
    property var withdrawn: []
    readonly property var messages: Logic.merge(root.history, root.local).filter(m => !m.id || !root.withdrawn.includes(m.id))
    property bool loaded: false
    property var places: ({})

    property var words: []
    readonly property var spoken: Logic.spokenOf(root.words, root.history)

    property var pending: []
    readonly property bool waiting: root.pending.length > 0
    property string error: ""
    property int watchers: 0
    property real offlineUntil: 0
    property bool away: false
    readonly property bool offline: root.away || !root.online && root.hub.local
    property var snapshot: ({
            made: 0,
            facts: 0
        })
    readonly property string earsPath: `${Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`}/diablo/ears.json`
    readonly property string presencePath: `${Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`}/diablo/presence.json`
    readonly property string lipsyncPath: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/diablo/lipsync.json`
    readonly property bool watching: root.watchers > 0
    property var voice: null
    property real voiceDelay: 0
    readonly property string voiceId: Logic.voiceMessage(root.voice, root.messages)
    property string readingId: ""
    property string readFailedId: ""
    property string readFailed: ""
    property var usage: null
    property bool usageOpen: false
    property var usageChoice: Logic.readUsageChoice("")
    readonly property bool usageStale: !root.usage || root.usage.days !== root.usageChoice.days
    property bool voiceCues: false
    readonly property string family: Qt.application.font.family
    readonly property int readSize: 23
    readonly property int nameSize: 20
    readonly property int totalSize: 40

    readonly property bool readingUsage: usageRun.running

    function tintOf(id: string): color {
        const tints = {
            claude: Appearance.colour.providerClaude,
            openrouter: Appearance.colour.providerOpenRouter,
            fish: Appearance.colour.providerFish,
            fireworks: Appearance.colour.providerFireworks,
            groq: Appearance.colour.providerGroq,
            cartesia: Appearance.colour.providerCartesia
        };
        return tints[id] ?? Appearance.colour.text;
    }
    property var ears: null
    property var hubTurns: []
    property real hubAt: 0
    readonly property var speakers: Logic.statusOf(root.ears, root.hubTurns, {
        pending: root.pending.map(t => ({
                    who: t.to,
                    step: t.step,
                    since: t.since
                })),
        addressed: root.addressed
    })

    property bool coaching: false
    readonly property var modes: Logic.modesOf(root.ears, root.coaching)

    readonly property string windowTitle: "Diablo"
    property bool app: false
    property bool shown: false
    readonly property bool windowOpen: root.app ? root.shown : ToplevelManager.toplevels.values.some(t => t.title === root.windowTitle && t.appId === "org.quickshell")
    property bool windowActive: false
    readonly property bool movable: root.app || root.windowOpen || !root.pending.some(turn => turn.viaLocal)
    readonly property string hubKey: `${root.hub.url} ${root.hub.token}`

    onHubKeyChanged: {
        feed.running = false;
        root.forgetTurns();
        feedAgain.restart();
    }

    function toggleVoiceCues(): void {
        root.voiceCues = !root.voiceCues;
        chosen.save(JSON.stringify({
            voiceCues: root.voiceCues
        }));
    }

    PrivateFile {
        id: chosen

        path: `${Config.stateDir}/diablo-chat.json`
        watched: true
        onLoaded: text => {
            try {
                root.voiceCues = JSON.parse(text).voiceCues === true;
            } catch (e) {}
        }
    }

    function tookVoice(text: string): void {
        const next = Logic.readVoice(text);
        root.voice = Logic.saying(next, Date.now() / 1000) ? next : null;
        if (root.voice)
            voiceGone.restart();
        if (root.readingId && next?.message === root.readingId && !next.speaking)
            root.readingId = "";
    }

    function readAloud(message: var): void {
        if (!message?.id || !message.text)
            return;
        root.readFailed = "";
        root.readingId = message.id;
        root.askEars(Logic.readRequest(message), message.id);
    }

    function stopReading(): void {
        root.readingId = "";
        root.askEars(Logic.stopReadRequest(), "");
    }

    function askEars(request: var, id: string): void {
        const run = askingEars.createObject(root, {
            messageId: id,
            body: request.body,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: "1"
            },
            command: [root.script, request.url, "X-Diablo-Ears: ", "post", "Content-Type: application/json"]
        });
        run.running = true;
    }

    function earsAnswered(id: string, text: string): void {
        if (!id || id !== root.readingId)
            return;
        const why = Logic.readFailure(text);
        if (!why) {
            readNever.restart();
            return;
        }
        root.readingId = "";
        root.readFailedId = id;
        root.readFailed = why;
        readForget.restart();
    }

    function showWindow(): void {
        if (root.app) {
            if (root.shown)
                Hypr.focusOwnWindow(root.windowTitle);
            root.shown = true;
            return;
        }
        if (handing.running || !root.movable)
            return;
        handing.parcel = Logic.handoff(root);
        handing.running = true;
    }

    function handedOver(parcel: string, ok: bool): void {
        if (!ok) {
            root.notify("Diablo", "The window did not open");
            return;
        }
        if (parcel !== Logic.handoff(root))
            return;
        root.draft = "";
        root.pool = [];
        root.later = [];
        root.replyTo = null;
        root.editing = null;
    }

    Process {
        id: handing

        property string parcel: ""

        command: [`${Quickshell.shellDir}/cli/banditshell`, "diablo", "open", "-"]
        stdinEnabled: true
        onStarted: {
            handing.write(handing.parcel);
            handing.stdinEnabled = false;
        }
        onExited: code => {
            handing.stdinEnabled = true;
            root.handedOver(handing.parcel, code === 0);
        }
    }

    function restore(): void {
        root.unpack(draftFile.reader.text());
        root.restored = true;
    }

    function pickUp(path: string): void {
        if (path && path !== parcelFile.path) {
            parcelFile.path = path;
            root.unpack(parcelFile.text());
        }
        root.showWindow();
    }

    FileView {
        id: parcelFile

        blockLoading: true
        printErrors: false
    }

    PrivateFile {
        id: draftFile

        path: root.app ? `${Config.stateDir}/diablo-draft.json` : ""
        blocking: true
    }

    property bool restored: false
    readonly property string unsent: root.app ? Logic.handoff(root) : ""

    onUnsentChanged: if (root.restored)
        keeping.restart()

    Timer {
        id: keeping

        interval: 400
        onTriggered: draftFile.save(root.unsent)
    }

    function unpack(text: string): void {
        const got = Logic.readHandoff(text);
        const brought = Images.rejoin(got.draft, got.files, root.pool.concat(root.later).map(t => t.name));
        root.draft = Logic.afterDraft(root.draft, brought.draft);
        if (got.addressed)
            root.addressed = got.addressed;
        if (got.replyTo || got.editing) {
            root.replyTo = got.replyTo;
            root.editing = got.editing;
        }
        root.later = root.later.concat(brought.files);
        root.attachLater();
    }

    function attachLater(): void {
        if (!root.online || !root.later.length)
            return;
        const files = root.later;
        root.later = [];
        files.forEach(file => {
            const tile = root.attach(file.path, file.name, file.path ? "" : file.id);
            if (tile?.linked && !root.tiles.includes(tile))
                root.draft = `${root.draft}${root.draft && !/\s$/.test(root.draft) ? " " : ""}${Images.markOf(tile.name)} `;
        });
    }

    onOnlineChanged: root.attachLater()

    function hideWindow(): void {
        root.shown = false;
        if (keeping.running) {
            keeping.stop();
            draftFile.save(root.unsent);
        }
    }

    function tookEvent(event: var): void {
        if (event?.kind === "busy")
            root.tookBusy(event);
        else if (event?.kind === "live_words")
            root.hear(event);
        else if (["message", "voiced", "voice_place"].includes(event?.kind) && event.section === "diablo")
            fresh.restart();
    }

    function hear(event: var): void {
        root.words = Logic.hearWords(root.words, event, Date.now());
        root.keepWords();
    }

    function keepWords(): void {
        const now = Date.now();
        if (root.words.some(w => w.until <= now))
            root.words = root.words.filter(w => w.until > now);
        lapse.interval = Math.max(1, Math.min(...root.words.map(w => w.until - now), 60000));
        lapse.running = root.words.length > 0;
    }

    Timer {
        id: lapse

        onTriggered: root.keepWords()
    }

    Timer {
        id: fresh

        interval: 60
        onTriggered: {
            if (historyRun.running)
                fresh.restart();
            else
                root.refresh();
        }
    }

    function tookBusy(event: var): void {
        const at = +event?.at || 0;
        if (!event || at < root.hubAt)
            return;
        root.hubAt = at;
        const before = root.hubTurns.length;
        root.hubTurns = Logic.followTurns(root.hubTurns, event, Date.now());
        if (root.hubTurns.length < before)
            coachRun.running = true;
    }

    function forgetTurns(): void {
        root.hubTurns = [];
        root.hubAt = 0;
        root.words = [];
    }

    property string draft: ""
    property string addressed: "Diablo"

    function recipient(text: string): string {
        return Logic.recipientOf(Images.unmarked(text, root.pool.filter(t => t.linked)), root.addressed, root.offline);
    }

    property var pool: []
    readonly property var tiles: Images.standing(root.pool, root.draft)
    property var later: []
    readonly property bool tilesReady: Logic.sendable(root.tiles)
    readonly property bool roomForFiles: Logic.hasRoom(root.tiles)
    property var replyTo: null
    property var editing: null
    property var stored: ({})
    property var fetching: ({})
    property var missing: ({})
    property var picks: ({})
    property var current: null
    property int tileCount: 0

    function attach(path: string, label: string, id: string): var {
        if (!path && !id || !root.roomForFiles || !root.online)
            return null;
        root.tileCount += 1;
        const name = Images.labelFor(label || Logic.baseName(path), root.pool.map(t => t.name).concat(label ? [] : Images.quoted(root.draft)));
        const type = Logic.typeOf(name);
        const tile = {
            key: `t${root.tileCount}`,
            path: path,
            name: name,
            type: type,
            linked: Logic.isImage(type),
            state: id ? "ready" : "uploading",
            id: id
        };
        root.pool = root.pool.concat([tile]);
        if (!id)
            root.upload(tile);
        return tile;
    }

    function upload(tile: var): void {
        const run = uploading.createObject(root, {
            key: tile.key,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, Logic.uploadUrl(root.hub.url, tile.name), "X-Diablo-Token: ", "upload", tile.path, `Content-Type: ${tile.type}`]
        });
        run.running = true;
    }

    function uploaded(key: string, text: string): void {
        const got = Logic.readUpload(text);
        const path = root.pool.find(t => t.key === key)?.path ?? "";
        if (got.id && path)
            origins.add(got.id, path);
        root.pool = root.pool.map(t => t.key !== key ? t : Object.assign({}, t, {
                state: got.state,
                id: got.id || "",
                type: got.type || t.type
            }));
    }

    function detach(key: string): void {
        root.pool = root.pool.filter(t => t.key !== key);
    }

    function again(key: string): void {
        const tile = root.tiles.find(t => t.key === key);
        if (!tile || tile.state !== "failed")
            return;
        root.pool = root.pool.map(t => t.key !== key ? t : Object.assign({}, t, {
                state: "uploading"
            }));
        root.upload(tile);
    }

    function paste(then: var): void {
        const run = pasting.createObject(root, {
            then: then,
            command: [root.pasteScript, `${root.cacheDir}/pasted`]
        });
        run.running = true;
    }

    function want(id: string): void {
        if (!id || !root.online || root.stored[id] || root.fetching[id])
            return;
        root.fetching = Object.assign({}, root.fetching, {
            [id]: true
        });
        const path = `${root.cacheDir}/files/${id}`;
        const run = fetchingRun.createObject(root, {
            fileId: id,
            path: path,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, Logic.fileUrl(root.hub.url, id), "X-Diablo-Token: ", "fetch", path]
        });
        run.running = true;
    }

    function fetched(id: string, path: string, ok: bool): void {
        root.fetching = Object.assign({}, root.fetching, {
            [id]: false
        });
        root.missing = Object.assign({}, root.missing, {
            [id]: !ok
        });
        if (ok)
            root.stored = Object.assign({}, root.stored, {
                [id]: path
            });
    }

    function wantFile(file: var): void {
        if (file.id && !file.path)
            root.want(file.id);
    }

    function pathOf(file: var): string {
        return file.path || root.stored[file.id] || "";
    }

    function sourceOf(file: var): string {
        return Images.urlOf(root.pathOf(file)) || (file.url ?? "");
    }

    function readSelection(then: var): void {
        answering.createObject(root, {
            then: (text, ok) => {
                if (ok)
                    then(text);
            },
            command: ["wl-paste", "--primary", "--no-newline", "--type", "text/plain;charset=utf-8"]
        }).running = true;
    }

    function placeOf(file: var, then: var): void {
        const here = file.path || origins.pathOf(file.id);
        if (!here) {
            root.placeOnHub(file, then);
            return;
        }
        answering.createObject(root, {
            then: (text, ok) => ok ? then(here) : root.placeOnHub(file, then),
            command: ["test", "-f", here]
        }).running = true;
    }

    function placeOnHub(file: var, then: var): void {
        const copy = root.stored[file.id] || file.url || "";
        if (!file.id || !root.online) {
            then(copy);
            return;
        }
        answering.createObject(root, {
            then: text => {
                const got = Logic.splitStatus(text);
                then(got.status === 200 && Images.readWhere(got.body) || root.stored[file.id] || copy);
            },
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, `${Logic.fileUrl(root.hub.url, file.id)}/where`, "X-Diablo-Token: ", "get"]
        }).running = true;
    }

    Component {
        id: answering

        Process {
            id: asked

            property var then: null
            property string said: ""

            stdout: StdioCollector {
                id: heard
            }

            onExited: code => {
                asked.then(heard.text, code === 0);
                asked.destroy(2000);
            }
        }
    }

    PrivateFile {
        id: origins

        property var rows: []

        function pathOf(id: string): string {
            return origins.rows.find(r => r.id === id)?.path ?? "";
        }

        function add(id: string, path: string): void {
            origins.rows = Images.remember(origins.rows, id, path, 500);
            origins.save(JSON.stringify(origins.rows));
        }

        path: `${Config.stateDir}/diablo-images.json`
        watched: true
        onLoaded: text => origins.rows = Images.readRemembered(text)
    }

    function replyWith(message: var): void {
        if (!message?.id)
            return;
        root.editing = null;
        root.replyTo = Logic.linkTo(message);
    }

    function edit(message: var): void {
        if (!message?.id || !message.mine || root.waiting)
            return;
        const loose = root.looseTiles();
        root.replyTo = null;
        root.editing = {
            id: message.id,
            text: message.text
        };
        const linked = Images.linked(message.text, message.files.filter(f => Logic.isImage(f.type)));
        root.pool = loose.concat(message.files.map(f => {
            root.tileCount += 1;
            return Object.assign({}, f, {
                key: `t${root.tileCount}`,
                linked: linked.includes(f),
                borrowed: true,
                state: "ready"
            });
        }));
    }

    function looseTiles(): var {
        return root.pool.filter(t => !t.linked && !t.borrowed);
    }

    function dropEdit(): void {
        root.editing = null;
        root.pool = root.looseTiles();
    }

    function rewrite(text: string): void {
        root.draft = Images.rewritten(text, root.tiles);
    }

    function editLast(): bool {
        const last = Logic.lastMine(root.messages);
        if (!last)
            return false;
        root.edit(last);
        return true;
    }

    function askAgain(message: var, detached: bool): void {
        if (!message?.id || message.mine || !root.online || root.waiting)
            return;
        root.withdrawn = root.withdrawn.concat([message.id]);
        root.begin("", {
            regenerates: message.id,
            to: Logic.speakerOf(message.name)
        }, null, detached);
    }

    function copy(text: string): void {
        if (!text)
            return;
        if (!root.app) {
            Clipboard.copy({
                text: text
            });
            return;
        }
        copying.createObject(root, {
            body: text
        }).running = true;
    }

    Component {
        id: copying

        Process {
            id: copier

            property string body: ""

            command: ["wl-copy", "-n"]
            stdinEnabled: true

            onStarted: {
                copier.write(copier.body);
                copier.stdinEnabled = false;
            }

            onRunningChanged: if (!copier.running)
                copier.destroy(2000)
        }
    }

    function stop(): void {
        if (!root.waiting)
            return;
        const stopped = root.pending;
        root.pending = [];
        stopped.forEach(turn => {
            if (turn.run)
                turn.run.running = false;
            turn.destroy(2000);
        });
        if (stopped.some(turn => !turn.viaLocal) && root.online)
            root.post(Logic.stopRequest(root.hub.url));
        root.refresh();
    }

    function act(action: var): void {
        if (!action || !root.online)
            return;
        root.post(Logic.actRequest(root.hub.url, action));
    }

    function answer(questionId: string, choice: int, detached: bool): void {
        if (!questionId || !root.online || root.picks[questionId] !== undefined)
            return;
        root.picks = Object.assign({}, root.picks, {
            [questionId]: choice
        });
        root.post(Logic.answerRequest(root.hub.url, questionId, choice, Logic.sentFrom(root.host, detached)));
    }

    function post(request: var): void {
        const run = posting.createObject(root, {
            body: request.body,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, request.url, "X-Diablo-Token: ", "post", "Content-Type: application/json"]
        });
        run.running = true;
    }

    function send(text: string, detached: bool): void {
        const said = String(text || "").trim();
        const files = root.tiles.filter(t => t.state === "ready");
        if ((!said && !files.length) || !root.ready || !root.tilesReady)
            return;
        const extra = {
            attachments: files.map(t => t.id),
            replyTo: root.replyTo?.id ?? "",
            edits: root.editing?.id ?? ""
        };
        if (root.editing)
            root.withdrawn = root.withdrawn.concat(root.messages.filter(m => m.id && +m.id >= +root.editing.id).map(m => m.id));
        const mine = root.mineOf(said, files, root.replyTo);
        root.replyTo = null;
        root.editing = null;
        root.begin(said, extra, mine, detached);
        root.pool = [];
    }

    function say(text: string, detached: bool): void {
        const said = text.trim();
        if (said && root.ready)
            root.begin(said, {}, root.mineOf(said, [], null), detached);
    }

    function mineOf(said: string, files: var, replyTo: var): var {
        return {
            id: "",
            mine: true,
            text: said,
            name: "",
            to: "",
            at: Date.now(),
            files: files.map(t => ({
                        id: t.id,
                        name: t.name,
                        type: t.type,
                        path: t.path
                    })),
            replyTo: replyTo,
            blocks: []
        };
    }

    function reached(turn: var, name: string): void {
        turn.to = name;
        root.local = root.local.map(m => m.mine && m.clientId === turn.clientId ? Object.assign({}, m, {
                to: name
            }) : m);
    }

    function begin(said: string, extra: var, mine: var, detached: bool): void {
        root.error = "";
        const turn = turning.createObject(root, {
            said: said,
            who: root.addressed,
            to: extra.to || root.recipient(said),
            clientId: `banditshell-${Date.now()}`
        });
        if (mine)
            root.local = root.local.concat([Object.assign({}, mine, {
                    clientId: turn.clientId
                })]);
        root.pending = root.pending.concat([turn]);
        if (!root.online || (root.hub.local && Date.now() < root.offlineUntil)) {
            root.away = root.online;
            root.askLocal(turn);
            return;
        }
        const request = Logic.chatRequest(root.hub.url, said, turn.clientId, turn.who, extra, Logic.sentFrom(root.host, detached));
        turn.run = talking.createObject(root, {
            turn: turn,
            body: request.body,
            environment: {
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            },
            command: [root.script, request.url, "X-Diablo-Token: ", "stream", "Content-Type: application/json"]
        });
        turn.run.running = true;
    }

    function askLocal(turn: var): void {
        turn.viaLocal = true;
        turn.status = 0;
        turn.error = "";
        turn.leftover = "";
        turn.partial = "";
        turn.step = "offline";
        root.reached(turn, "Diablo");
        turn.run = talking.createObject(root, {
            turn: turn,
            body: turn.said,
            command: [root.localScript]
        });
        turn.run.running = true;
    }

    function settled(turn: var): void {
        root.pending = root.pending.filter(t => t !== turn);
        turn.destroy(2000);
    }

    function take(line: string, turn: var, run: var): void {
        if (!root.pending.includes(turn) || turn.run !== run)
            return;
        const got = Logic.readLine(line);
        if (got.status)
            turn.status = got.status;
        if (got.other)
            turn.leftover += `${got.other}\n`;
        if (got.persona)
            root.reached(turn, Logic.speakerOf(got.persona));
        if (got.step)
            turn.step = got.step;
        if (got.step && got.step !== "thinking" && turn.viaLocal)
            turn.partial = "";
        if (got.error)
            turn.error = got.error;
        if (got.delta)
            turn.partial += got.delta;
        if (got.reply)
            root.answered(turn, got.reply);
        else if (got.finished && !turn.error && turn.partial.trim())
            root.answered(turn, {
                id: "",
                asked: "",
                text: turn.partial,
                persona: ""
            });
    }

    function answered(turn: var, reply: var): void {
        root.local = Logic.withReply(root.local, turn.clientId, reply.asked, {
            id: reply.id,
            mine: false,
            text: reply.text.trim(),
            acted: (reply.acted ?? "").trim(),
            name: Logic.nameOf(reply.persona),
            at: Date.now(),
            offline: turn.viaLocal,
            files: [],
            replyTo: null,
            blocks: []
        });
        root.settled(turn);
        if (!turn.viaLocal)
            root.refresh();
        if (root.app || !root.windowOpen || turn.viaLocal)
            root.tell(Logic.nameOf(reply.persona), reply.text);
    }

    function tell(title: string, body: string): void {
        if (root.watchers - (root.shown && !root.windowActive ? 1 : 0) <= 0)
            root.notify(title, body);
    }

    function ended(turn: var, run: var): void {
        if (!root.pending.includes(turn) || turn.run !== run)
            return;
        if (!turn.viaLocal && Logic.fallsBack(turn.status, turn.error, root.hub.local)) {
            root.offlineUntil = Date.now() + 60000;
            root.away = true;
            root.askLocal(turn);
            return;
        }
        root.error = turn.error || (turn.viaLocal && !turn.status ? "Diablo did not answer offline either" : Logic.failure(turn.status, turn.leftover));
        root.settled(turn);
        root.tell(turn.to || "Diablo", root.error);
    }

    function refresh(): void {
        if (!root.online || historyRun.running)
            return;
        historyRun.environment = {
            BANDITSHELL_ASSISTANT_KEY: root.hub.token
        };
        historyRun.command = [root.script, Logic.historyUrl(root.hub.url, 60), "X-Diablo-Token: ", "get"];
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
        const places = Logic.readPlaces(got.body);
        if (JSON.stringify(places) !== JSON.stringify(root.places))
            root.places = places;
        root.local = Logic.unstored(root.local, root.history);
        root.loaded = true;
    }

    function watch(): void {
        root.watchers += 1;
        hostFile.reload();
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

    FileView {
        path: root.watching ? root.earsPath : ""
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.ears = Logic.readEars(text()) ?? root.ears
        onLoadFailed: root.ears = null
    }

    FileView {
        path: root.watching ? root.presencePath : ""
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.tookVoice(text())
        onLoadFailed: root.voice = null
    }

    FileView {
        path: root.watching ? root.lipsyncPath : ""
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.voiceDelay = Logic.readDelay(text())
    }

    Timer {
        id: voiceGone

        interval: 5000
        repeat: true
        onTriggered: if (!Logic.saying(root.voice, Date.now() / 1000)) {
            root.voice = null;
            voiceGone.stop();
        }
    }

    Timer {
        id: readNever

        interval: 30000
        onTriggered: if (root.voice?.message !== root.readingId)
            root.readingId = ""
    }

    Timer {
        id: readForget

        interval: 6000
        onTriggered: root.readFailed = ""
    }

    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.windowOpen && root.usageOpen && root.online
        onTriggered: root.readUsage()
    }

    function readUsage(): void {
        usageRun.running = false;
        usageRun.days = root.usageChoice.days;
        usageRun.running = true;
    }

    function chooseUsage(change: var): void {
        const days = root.usageChoice.days;
        root.usageChoice = Object.assign({}, root.usageChoice, change);
        usageFile.save(JSON.stringify(root.usageChoice));
        if (root.usageChoice.days !== days)
            root.readUsage();
    }

    PrivateFile {
        id: usageFile

        path: `${Config.stateDir}/diablo-usage.json`
        onLoaded: text => root.usageChoice = Logic.readUsageChoice(text)
    }

    Process {
        id: usageRun

        property int days: 30

        environment: ({
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            })
        command: [root.script, Logic.usageUrl(root.hub.url, usageRun.days), "X-Diablo-Token: ", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const got = Logic.splitStatus(text);
                if (got.status === 200)
                    root.usage = Logic.readUsage(got.body, usageRun.days) ?? root.usage;
            }
        }
    }

    Process {
        id: feed

        readonly property bool wanted: root.watching && root.online

        running: feed.wanted
        environment: ({
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            })
        command: [root.script, Logic.eventsUrl(root.hub.url), "X-Diablo-Token: ", "follow"]
        stdout: SplitParser {
            onRead: line => {
                silence.restart();
                root.tookEvent(Logic.readEvent(line));
            }
        }
        onStarted: silence.restart()
        onExited: {
            silence.stop();
            root.forgetTurns();
            if (feed.wanted)
                feedAgain.restart();
        }
    }

    Timer {
        id: feedAgain

        interval: 3000
        onTriggered: feed.running = Qt.binding(() => feed.wanted)
    }

    Timer {
        id: silence

        interval: 35000
        onTriggered: feed.running = false
    }

    Timer {
        interval: 30000
        repeat: true
        triggeredOnStart: true
        running: feed.running
        onTriggered: {
            busyRun.running = true;
            coachRun.running = true;
        }
    }

    Process {
        id: coachRun

        environment: ({
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            })
        command: [root.script, Logic.settingUrl(root.hub.url, "japanese.coach"), "X-Diablo-Token: ", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const got = Logic.splitStatus(text);
                if (got.status === 200)
                    root.coaching = Logic.settingOn(got.body);
            }
        }
    }

    Process {
        id: busyRun

        environment: ({
                BANDITSHELL_ASSISTANT_KEY: root.hub.token
            })
        command: [root.script, Logic.busyUrl(root.hub.url), "X-Diablo-Token: ", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const got = Logic.splitStatus(text);
                if (got.status === 200 && feed.running)
                    root.tookBusy(Logic.parse(got.body));
            }
        }
    }

    Timer {
        interval: 4000
        repeat: true
        running: root.watchers > 0 && root.online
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
        id: uploading

        Process {
            id: up

            property string key: ""

            stdout: StdioCollector {
                onStreamFinished: root.uploaded(up.key, text)
            }

            onRunningChanged: if (!up.running)
                up.destroy(2000)
        }
    }

    Component {
        id: fetchingRun

        Process {
            id: down

            property string fileId: ""
            property string path: ""

            onExited: code => root.fetched(down.fileId, down.path, code === 0)

            onRunningChanged: if (!down.running)
                down.destroy(2000)
        }
    }

    Component {
        id: pasting

        Process {
            id: paster

            property var then: null

            stdout: StdioCollector {
                onStreamFinished: {
                    const paths = text.split("\n").map(l => l.trim()).filter(Boolean);
                    paster.then(paths);
                }
            }

            onRunningChanged: if (!paster.running)
                paster.destroy(2000)
        }
    }

    Component {
        id: askingEars

        Process {
            id: earsRun

            property string messageId: ""
            property string body: ""

            stdinEnabled: true

            onStarted: {
                earsRun.write(earsRun.body);
                earsRun.stdinEnabled = false;
            }

            stdout: StdioCollector {
                onStreamFinished: root.earsAnswered(earsRun.messageId, text)
            }

            onRunningChanged: if (!earsRun.running)
                earsRun.destroy(2000)
        }
    }

    Component {
        id: posting

        Process {
            id: poster

            property string body: ""

            stdinEnabled: true

            onStarted: {
                poster.write(poster.body);
                poster.stdinEnabled = false;
            }

            onExited: root.refresh()

            onRunningChanged: if (!poster.running)
                poster.destroy(2000)
        }
    }

    Component {
        id: turning

        QtObject {
            id: turn

            property string said: ""
            property string who: ""
            property string to: ""
            property string clientId: ""
            property bool viaLocal: false
            property int status: 0
            property string step: ""
            property string error: ""
            property string partial: ""
            property string leftover: ""
            property real since: Date.now()
            property var run: null

            onStepChanged: turn.since = Date.now()
        }
    }

    Component {
        id: talking

        Process {
            id: run

            property var turn: null
            property string body: ""

            stdinEnabled: true

            onStarted: {
                run.write(run.body);
                run.stdinEnabled = false;
            }

            stdout: SplitParser {
                onRead: line => root.take(line, run.turn, run)
            }

            onExited: root.ended(run.turn, run)

            onRunningChanged: if (!run.running)
                run.destroy(2000)
        }
    }
}
