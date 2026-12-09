pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "arc-sounds.js" as ArcSoundsCommand
import "../../services/dies-with-shell.js" as DiesWithShell

Singleton {
    id: root

    readonly property var names: ["hover", "open", "ring", "select", "cancel", "edge", "tick0", "tick1", "tick2", "tick3", "tick4"]
    readonly property real volume: 0.55
    readonly property string helperPath: Quickshell.shellPath("bin/bs-sound")
    readonly property int attempts: 3
    property int users: 0
    readonly property bool wanted: root.users > 0
    property bool probed: false
    property bool effects: false
    property int failures: 0
    property double startedAt: 0

    onWantedChanged: root.sync()

    function fileFor(name: string): string {
        return Quickshell.shellPath(`assets/sounds/arc/${name}.wav`);
    }

    function play(name: string): void {
        if (!root.names.includes(name))
            return;
        if (player.running)
            player.write(`${name}\n`);
        else
            fallback.item?.play(name);
    }

    function sync(): void {
        if (!root.wanted) {
            retry.stop();
            player.running = false;
            root.probed = false;
            root.effects = false;
        } else if (!root.probed) {
            probe.running = true;
        } else if (!root.effects && !player.running && !retry.running) {
            player.running = true;
        }
    }

    Process {
        id: probe

        command: ["sh", "-c", "[ -x \"$1\" ]", "sh", root.helperPath]

        onExited: code => {
            root.effects = code !== 0 || root.failures >= root.attempts;
            root.probed = true;
            root.sync();
        }
    }

    Process {
        id: player

        command: DiesWithShell.command(ArcSoundsCommand.helper(root.helperPath, root.volume, root.names.map(name => root.fileFor(name))))
        stdinEnabled: true

        onRunningChanged: if (player.running)
            root.startedAt = Date.now()
        onExited: {
            if (!root.wanted)
                return;
            root.failures = Date.now() - root.startedAt > 60000 ? 1 : root.failures + 1;
            if (root.failures >= root.attempts)
                root.effects = true;
            else
                retry.restart();
        }
    }

    Timer {
        id: retry

        interval: 2000 * Math.pow(2, Math.max(0, root.failures - 1))
        onTriggered: root.sync()
    }

    Loader {
        id: fallback

        active: root.effects
        source: Qt.resolvedUrl("ArcSoundEffects.qml")
    }
}
