pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config
import "privacy.js" as Logic

Singleton {
    id: root

    readonly property bool enabled: Notices.live && Config.values.island.moments.privacy

    readonly property var snapshot: ({
            nodes: Pipewire.nodes.values.map(n => ({
                        id: n.id,
                        props: n.properties
                    })),
            links: Pipewire.links.values.map(l => ({
                        source: l.source?.id ?? -1,
                        target: l.target?.id ?? -1,
                        active: l.state === PwLinkState.Active
                    }))
        })

    readonly property var quiet: ({
            mic: Dictation.live || (ScreenRecorder.recording && ScreenRecorder.sound),
            screen: ScreenRecorder.recording
        })

    property var mockedUsages: null

    readonly property var usages: root.mockedUsages ?? (root.enabled ? Logic.usages(root.snapshot, root.quiet) : [])

    property var posted: []

    property var heard: []

    readonly property var micUsage: root.usages.find(u => u.kind === "mic") ?? null

    readonly property var micRow: root.micUsage ? {
        key: "privacy:privacy:mic",
        id: "privacy:mic",
        kind: "privacy",
        style: "privacy",
        text: Logic.usageSpec(root.micUsage).text,
        detail: "",
        icon: "mic",
        pressable: true,
        data: {
            privacy: "mic",
            apps: root.micUsage.apps
        }
    } : null

    property var listeners: []
    property var found: []
    property var mocked: null
    property string heardKey: ""

    function find(guess: string): var {
        const lower = guess.toLowerCase();
        const entry = Apps.entryFor(guess) ?? Apps.all.find(e => (e.name ?? "").toLowerCase() === lower || (e.id ?? "").split(".").pop().toLowerCase() === lower);
        return entry ? {
            name: entry.name,
            spec: AppIcons.markFor(entry.id, "")
        } : null;
    }

    function known(name: string): var {
        return Logic.known(name, root.find);
    }

    readonly property var holders: Logic.holders(root.usages, root.listeners, root.find)

    property bool again: false

    function listen(): void {
        if (root.mocked) {
            root.listeners = root.mocked;
            return;
        }
        if (dump.running || names.running) {
            root.again = true;
            return;
        }
        dump.running = true;
    }

    function take(rows: var): void {
        if (root.again) {
            root.again = false;
            Qt.callLater(root.listen);
        }
        root.listeners = root.heardKey === "" ? [] : rows;
    }

    function mock(usages: var, rows: var): void {
        root.mocked = rows;
        root.listeners = rows ?? [];
        root.mockedUsages = usages;
    }

    function settle(): void {
        const diff = Logic.changes(root.posted, root.usages);
        root.posted = root.usages;
        const mic = root.usages.find(u => u.kind === "mic") ?? null;
        const hushed = root.quiet.mic ? Logic.usages(root.snapshot, {}).find(u => u.kind === "mic") ?? null : null;
        const step = Logic.micStep(root.heard, mic, micMoment.running, hushed);
        root.heard = step.heard;
        const heardKey = mic ? mic.apps.join("\n") : "";
        if (heardKey !== root.heardKey) {
            root.heardKey = heardKey;
            if (mic)
                root.listen();
            else if (!root.mocked)
                root.listeners = [];
        }
        if (!mic)
            micMoment.stop();
        else if (step.announce)
            micMoment.restart();
        for (const usage of diff.push)
            if (usage.kind !== "mic" || step.post)
                Activities.push(Logic.usageSpec(usage));
        for (const id of diff.end)
            Activities.remove(id);
    }

    onUsagesChanged: root.settle()

    Component.onCompleted: root.settle()

    Timer {
        id: micMoment

        interval: Notices.glanceMs
        onTriggered: Activities.remove("privacy:mic")
    }

    Process {
        id: dump

        command: ["pw-dump"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.found = Logic.listeners(text);
                const pids = root.found.map(l => String(l.pid)).filter(pid => pid !== "0");
                if (pids.length === 0) {
                    root.take(Logic.named(root.found, ""));
                    return;
                }
                names.command = ["sh", "-c", 'for p; do [ -r "/proc/$p/cmdline" ] || continue; printf "%s\\t%s\\t%s\\n" "$p" "$(tr "\\0" " " < "/proc/$p/cmdline")" "$(tail -n 1 "/proc/$p/cgroup" 2>/dev/null)"; done', "sh", ...pids];
                names.running = true;
            }
        }
    }

    Process {
        id: names

        stdout: StdioCollector {
            onStreamFinished: root.take(Logic.named(root.found, text))
        }
    }

    PwObjectTracker {
        objects: [...Pipewire.nodes.values, ...Pipewire.links.values]
    }
}
