pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "chat-networks.js" as Logic

Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`
    readonly property string folder: `${root.configHome}/BeeperTexts`
    readonly property string tokenFile: `${root.configHome}/banditshell/beeper-token.json`
    readonly property string choiceFile: `${Config.stateDir}/beeper-pictures`
    readonly property string script: Quickshell.shellPath("scripts/beeper-chats.py")

    property var waiting: []
    property var asking: []
    property var wanting: []

    property bool connected: false
    property bool skipped: false
    property string connecting: ""

    readonly property bool offer: !root.connected && !root.skipped && root.picturesMissing

    readonly property var words: ({
            title: "Show Beeper pictures",
            connect: "Connect",
            waiting: "Approve in your browser",
            closed: "Beeper isn't running",
            failed: "Couldn't connect to Beeper",
            landingTitle: "Beeper is connected"
        })

    readonly property string spoken: root.words[root.connecting] ?? root.words.title

    function ask(entry: var): void {
        if (!entry || !Logic.relayed(entry) || root.waiting.includes(entry))
            return;
        root.waiting = [...root.waiting, entry];
        soon.restart();
    }

    function run(): void {
        if (reader.running || root.waiting.length === 0)
            return;
        const span = Logic.windowOf(root.waiting);
        if (!span) {
            root.waiting = [];
            return;
        }
        root.asking = root.waiting;
        root.waiting = [];
        reader.command = ["python3", "-I", root.script, "rows", root.folder, String(Math.round(span.since)), String(Math.round(span.until))];
        reader.running = true;
    }

    function take(text: string): void {
        let rows = [];
        try {
            rows = JSON.parse(text);
        } catch (e) {
            rows = [];
        }
        const missed = [];
        const wants = [];
        for (const entry of root.asking) {
            const row = Logic.pick(rows, entry);
            if (!row) {
                if (!entry.chatTried)
                    missed.push(entry);
                entry.chatTried = true;
                continue;
            }
            entry.network = Logic.networkOf(row.account)?.cls ?? "";
            entry.chatMedia = row.media ?? "";
            entry.chatPicture = row.picture ? `file://${row.picture}` : "";
            entry.chatAvatarMedia = row.avatar ?? "";
            entry.chatAvatar = row.face ? `file://${row.face}` : "";
            entry.chatSender = row.sender ?? "";
            entry.chatSenderMedia = row.senderAvatar ?? "";
            entry.chatSenderFace = row.senderFace ? `file://${row.senderFace}` : "";
            if (root.lacks(entry))
                wants.push(entry);
        }
        root.asking = [];
        root.want(wants);
        if (missed.length > 0) {
            root.waiting = [...root.waiting, ...missed];
            later.restart();
        } else if (root.waiting.length > 0) {
            soon.restart();
        }
    }

    function lacks(entry: var): bool {
        return !!entry.chatMedia && !entry.chatPicture || !!entry.chatAvatarMedia && !entry.chatAvatar || !!entry.chatSenderMedia && !entry.chatSenderFace;
    }

    readonly property bool picturesMissing: root.wanting.some(e => !!e.chatMedia && !e.chatPicture)

    function want(entries: var): void {
        const alive = root.wanting.filter(e => !!e && !e.leaving && root.lacks(e));
        for (const entry of entries)
            if (!alive.includes(entry))
                alive.push(entry);
        root.wanting = alive;
        root.fetch();
    }

    function fetch(): void {
        if (!root.connected || fetcher.running || root.wanting.length === 0)
            return;
        const urls = [];
        for (const entry of root.wanting)
            for (const url of [entry.chatPicture ? "" : entry.chatMedia, entry.chatAvatar ? "" : entry.chatAvatarMedia, entry.chatSenderFace ? "" : entry.chatSenderMedia])
                if (url && !urls.includes(url))
                    urls.push(url);
        fetcher.command = ["python3", "-I", root.script, "fetch", root.folder, root.tokenFile, ...urls];
        fetcher.running = true;
    }

    function got(text: string): void {
        let reply = {};
        try {
            reply = JSON.parse(text) ?? {};
        } catch (e) {
            reply = {};
        }
        const pictures = reply.pictures ?? {};
        for (const entry of root.wanting) {
            if (pictures[entry.chatMedia])
                entry.chatPicture = `file://${pictures[entry.chatMedia]}`;
            if (pictures[entry.chatAvatarMedia])
                entry.chatAvatar = `file://${pictures[entry.chatAvatarMedia]}`;
            if (pictures[entry.chatSenderMedia])
                entry.chatSenderFace = `file://${pictures[entry.chatSenderMedia]}`;
        }
        root.wanting = root.wanting.filter(e => root.lacks(e));
        if (reply.state === "signed-out")
            root.connected = false;
    }

    function connect(): void {
        if (connector.running)
            return;
        root.connecting = "waiting";
        const page = `<!doctype html><meta charset="utf-8"><title>${root.words.landingTitle}</title><body style="font:16px system-ui;display:grid;place-items:center;height:90vh;color-scheme:light dark"><h1 style="font-weight:500">${root.words.landingTitle}</h1>`;
        connector.command = ["python3", "-I", Quickshell.shellPath("scripts/beeper-connect.py"), root.tokenFile, page];
        connector.running = true;
    }

    function heard(line: string): void {
        let said = {};
        try {
            said = JSON.parse(line) ?? {};
        } catch (e) {
            return;
        }
        if (said.state === "open" && said.url)
            Quickshell.execDetached(["xdg-open", said.url]);
        else if (said.state === "connected") {
            root.connecting = "";
            token.reload();
        } else if (said.state === "closed")
            root.connecting = "closed";
        else if (said.state)
            root.connecting = "failed";
    }

    function skip(): void {
        root.skipped = true;
        choice.setText("skip\n");
    }

    onConnectedChanged: root.fetch()

    Timer {
        id: soon

        interval: 1500
        onTriggered: root.run()
    }

    Timer {
        id: later

        interval: 10000
        onTriggered: root.run()
    }

    Process {
        id: reader

        stdout: StdioCollector {
            onStreamFinished: root.take(text)
        }
    }

    Process {
        id: fetcher

        stdout: StdioCollector {
            onStreamFinished: root.got(text)
        }
    }

    Process {
        id: connector

        stdout: SplitParser {
            onRead: line => root.heard(line)
        }
    }

    FileView {
        id: token

        path: root.tokenFile
        printErrors: false
        onLoaded: root.connected = token.text().includes("\"token\"")
        onLoadFailed: root.connected = false
    }

    FileView {
        id: choice

        path: root.choiceFile
        printErrors: false
        onLoaded: root.skipped = choice.text().trim() === "skip"
    }
}
