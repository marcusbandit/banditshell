pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    property string part: ""
    property string screen: ""
    property string words: ""
    property bool tuned: false

    readonly property bool on: root.part !== "" && !Host.guest && !root.elsewhere

    readonly property bool elsewhere: {
        const windows = [].concat(...Object.values(Hypr.clients)).filter(c => Hypr.classOf(c) === Host.appId);
        return windows.length > 0 && !windows.some(c => root.inView(c));
    }

    function inView(client: var): bool {
        return Quickshell.screens.some(s => Hypr.shownClientsOn(s).includes(client));
    }

    function windowsOn(screen: var): var {
        return Hypr.shownClientsOn(screen).filter(c => Hypr.classOf(c) === Host.appId).map(c => c.lastIpcObject).filter(o => o?.at && o?.size).map(o => Qt.rect(o.at[0] - (screen?.x ?? 0), o.at[1] - (screen?.y ?? 0), o.size[0], o.size[1]));
    }

    function holds(part: string, screen: string): bool {
        return root.on && root.part === part && root.screen === screen;
    }

    function show(part: string, screen: string): void {
        if (link.ask("show", [part, screen], true))
            return;
        root.screen = screen;
        root.words = "";
        root.part = part;
    }

    function say(words: string): void {
        if (!link.ask("say", [words], true))
            root.words = words;
    }

    function tune(pairs: var): void {
        if (link.ask("tune", [pairs], true))
            return;
        root.tuned = true;
        Config.preview(pairs);
    }

    SharedService {
        id: link

        name: "livePreview"
        owner: root
        acts: ["show", "tune", "say"]
    }

    Connections {
        target: Host

        function onArrived(): void {
            root.part = "";
        }

        function onLeft(): void {
            root.part = "";
            if (root.tuned)
                Config.reread();
            root.tuned = false;
        }
    }
}
