pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "chat-networks.js" as Logic

Singleton {
    id: root

    readonly property string folder: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/BeeperTexts`

    property var waiting: []
    property var asking: []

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
        reader.command = ["python3", "-I", Quickshell.shellPath("scripts/beeper-chats.py"), root.folder, String(Math.round(span.since)), String(Math.round(span.until))];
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
        for (const entry of root.asking) {
            const row = Logic.pick(rows, entry);
            if (!row) {
                if (!entry.chatTried)
                    missed.push(entry);
                entry.chatTried = true;
                continue;
            }
            entry.network = Logic.networkOf(row.account)?.cls ?? "";
            entry.chatPicture = row.picture ? `file://${row.picture}` : "";
        }
        root.asking = [];
        if (missed.length > 0) {
            root.waiting = [...root.waiting, ...missed];
            later.restart();
        } else if (root.waiting.length > 0) {
            soon.restart();
        }
    }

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
}
