pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import "dictation-events.js" as DictationEvents

Singleton {
    id: root

    readonly property string dataDir: Quickshell.env("GVOICE_HOME") || `${Quickshell.env("HOME")}/.local/share/gvoice`
    readonly property string path: `${root.dataDir}/history.json`


    property var entries: []

    property bool loaded: false

    property bool present: false

    readonly property string socketPath: `${root.dataDir}/events.sock`

    property string phase: "idle"
    property string lang: "auto"

    readonly property bool live: root.phase !== "idle"

    property string note: ""
    property string lastNote: ""
    readonly property string words: root.note || (root.shown ? "" : root.lastNote)

    signal noted(text: string)

    readonly property bool shown: root.live || root.cancelled || root.note !== ""

    property bool canCancel: false
    property bool cancelled: false
    property var cancelledTyped: null
    property bool restorable: false
    property bool restoring: false
    property bool cancelledKept: false
    readonly property bool offersRestore: root.cancelled && root.cancelledKept && root.restorable && root.phase === "idle"
    readonly property string outcome: DictationEvents.outcome(root.cancelledTyped)
    readonly property int cancelledMs: root.cancelledKept ? 8000 : 2500
    readonly property bool cancellable: root.canCancel && (root.phase === "listening" || root.phase === "processing" && !root.restoring)

    SharedService {
        id: link

        name: "dictation"
        owner: root
        keys: ["lang"]
    }

    function say(note: string): void {
        root.note = note;
        root.lastNote = note;
        noteTimer.restart();
        root.noted(note);
    }

    function cancel(): void {
        if (!root.cancellable || stop.running)
            return;
        stop.command = ["sh", "-c", 'exec "$(command -v voice || printf %s "$HOME/bin/voice")" "$@"', "voice", "cancel", "--from", "island"];
        stop.running = true;
    }

    function restore(): void {
        if (!root.offersRestore || restoreRun.running)
            return;
        restoreRun.command = ["sh", "-c", 'exec "$(command -v voice || printf %s "$HOME/bin/voice")" "$@"', "voice", "restore"];
        restoreRun.running = true;
    }

    Process {
        id: restoreRun

        stderr: SplitParser {
            onRead: line => console.warn("Dictation:", line)
        }
    }

    function toggleStream(): void {
        if (voiceToggle.running)
            return;
        voiceToggle.command = ["sh", "-c", 'exec "$(command -v voice || printf %s "$HOME/bin/voice")" "$@"', "voice", "stream"];
        voiceToggle.running = true;
    }

    Process {
        id: stop

        stderr: SplitParser {
            onRead: line => console.warn("Dictation:", line)
        }
    }

    Process {
        id: voiceToggle

        stderr: SplitParser {
            onRead: line => console.warn("Dictation:", line)
        }
    }

    Timer {
        running: root.cancelled && !root.note
        interval: root.cancelledMs
        onTriggered: root.cancelled = false
    }

    Timer {
        id: noteTimer

        interval: 4000
        onTriggered: {
            if (root.live || root.cancelled)
                root.lastNote = "";
            root.note = "";
        }
    }

    readonly property string langTag: root.lang === "auto" ? "" : root.lang.startsWith("en") ? "EN" : root.lang.startsWith("da") ? "DK" : root.lang.startsWith("ja") ? "JP" : root.lang.split(/[-_]/)[0].toUpperCase()

    readonly property int levelCount: 128
    property var levels: []

    function quiet(): void {
        const blank = [];
        for (let i = 0; i < root.levelCount; i++)
            blank.push(0);
        root.levels = blank;
    }

    function heard(level: real): void {
        const next = root.levels.slice(1);
        next.push(level);
        root.levels = next;
    }

    onPhaseChanged: {
        if (root.phase !== "idle")
            root.cancelled = false;
        if (root.phase === "listening") {
            root.note = "";
            root.lastNote = "";
            root.quiet();
        }
    }

    Component.onCompleted: root.quiet()

    Loader {
        id: events

        active: !Host.guest
        sourceComponent: eventSocket

        readonly property bool up: item?.connected ?? false

        onUpChanged: if (!up) {
            root.phase = "idle";
            root.canCancel = false;
            root.restorable = false;
            root.restoring = false;
            root.quiet();
        }
    }

    Component {
        id: eventSocket

        Socket {
            path: root.socketPath
            connected: true

            parser: SplitParser {
                splitMarker: "\n"
                onRead: line => {
                    const e = DictationEvents.read(line);
                    if (!e)
                        return;
                    root.canCancel = e.canCancel;
                    root.restorable = e.restorable;
                    root.restoring = e.restoring;
                    if (e.cancelled) {
                        root.note = "";
                        root.lastNote = "";
                        root.cancelledTyped = e.typed;
                        root.cancelledKept = e.kept;
                        root.cancelled = true;
                    }
                    if (e.phase !== null)
                        root.phase = e.phase;
                    if (e.lang !== null)
                        root.lang = e.lang;
                    if (e.note)
                        root.say(e.note);
                    if (e.level !== null && root.phase === "listening")
                        root.heard(e.level);
                }
            }
        }
    }

    Backoff {
        base: 2000
        cap: 30000
        running: !events.up && !Host.guest
        onDue: {
            events.active = false;
            events.active = true;
        }
    }

    function shape(e: var): var {
        return {
            id: e.id,
            kind: "speech",
            text: e.text ?? "",
            recorded: (e.at ?? 0) * 1000,

            pinned: false
        };
    }

    readonly property int echoWindow: 15000

    function said(text: string): bool {
        const needle = (text ?? "").trim();
        if (!needle)
            return false;
        const cut = Date.now() - root.echoWindow;
        return root.entries.some(e => e.recorded >= cut && (e.text ?? "").trim() === needle);
    }

    function search(needle: string): var {
        if (!needle)
            return root.entries;
        return root.entries.filter(e => Clipboard.tier(e, needle) > Clipboard.tierNone);
    }

    function use(entry: var): void {
        if (!entry?.id)
            return;
        root.run(["use", entry.id]);
    }

    function clear(): void {
        root.run(["drop", "all"]);
    }

    readonly property string settingsPath: Quickshell.env("GVOICE_SETTINGS") || `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/gvoice/settings.json`

    property string output: "auto"
    property string microphone: "default"
    readonly property string languageCode: DictationEvents.languageCode(root.lang)

    function setOutput(mode: string): void {
        root.output = mode;
        root.run(["option", "output", mode]);
    }

    function setMicrophone(name: string): void {
        root.microphone = name;
        root.run(["option", "microphone", name]);
    }

    function setLanguage(code: string): void {
        root.run(["lang", code]);
    }

    FileView {
        id: options

        path: root.settingsPath

        watchChanges: true
        printErrors: false

        onLoaded: {
            const read = DictationEvents.dictationSettings(text());
            root.output = read.output;
            root.microphone = read.microphone;
        }
        onFileChanged: reload()
    }

    function drop(entry: var): void {
        if (!entry?.id)
            return;

        root.entries = root.entries.filter(e => e.id !== entry.id);
        root.run(["drop", entry.id]);
    }

    property var queued: []

    function run(args: var): void {
        root.queued = root.queued.concat([args]);
        root.advance();
    }

    function advance(): void {
        if (poke.running || !root.queued.length)
            return;
        const next = root.queued[0];
        root.queued = root.queued.slice(1);
        poke.command = ["sh", "-c", 'exec "$(command -v voice || printf %s "$HOME/bin/voice")" "$@"', "voice", ...next];
        poke.running = true;
    }

    Process {
        id: poke

        onExited: code => {
            if (code !== 0) {
                options.reload();
                store.reload();
            }
            root.advance();
        }

        stderr: SplitParser {
            onRead: line => console.warn("Dictation:", line)
        }
    }

    FileView {
        id: store

        path: root.path

        watchChanges: true
        printErrors: false

        onLoaded: root.absorb(text())
        onFileChanged: reload()

        onLoadFailed: err => {
            root.loaded = true;
            root.present = false;
            root.entries = [];
            if (err !== FileViewError.FileNotFound)
                console.warn(`Dictation: could not read ${root.path} (${err}).`);

        }
    }

    function absorb(raw: string): void {
        root.loaded = true;
        let data;
        try {
            data = JSON.parse(raw);
        } catch (e) {
            console.warn("Dictation: history.json did not parse; showing nothing.");
            root.present = false;
            root.entries = [];
            return;
        }
        if (!Array.isArray(data)) {
            root.present = false;
            root.entries = [];
            return;
        }
        root.present = true;
        root.entries = data.filter(e => e && e.text).map(e => root.shape(e));
    }
}
