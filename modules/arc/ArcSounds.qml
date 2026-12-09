import QtQuick
import Quickshell
import Quickshell.Io
import "arc-sounds.js" as ArcSoundsCommand

Item {
    id: root

    readonly property var names: ["hover", "open", "ring", "select", "cancel", "edge", "tick0", "tick1", "tick2", "tick3", "tick4"]
    readonly property real volume: 0.55
    readonly property int attempts: 3
    property int failures: 0
    property double startedAt: 0

    function fileFor(name: string): string {
        return Quickshell.shellPath(`assets/sounds/arc/${name}.wav`);
    }

    function play(name: string): void {
        if (!root.names.includes(name))
            return;
        if (player.running)
            player.write(`${name}\n`);
        else
            Quickshell.execDetached(ArcSoundsCommand.fallback(root.volume, root.fileFor(name)));
    }

    Process {
        id: player

        command: ArcSoundsCommand.helper(Quickshell.shellPath("bin/bs-sound"), root.volume, root.names.map(name => root.fileFor(name)))
        stdinEnabled: true
        running: true

        onRunningChanged: if (player.running)
            root.startedAt = Date.now()
        onExited: {
            root.failures = Date.now() - root.startedAt > 60000 ? 1 : root.failures + 1;
            if (root.failures < root.attempts)
                retry.restart();
        }
    }

    Timer {
        id: retry

        interval: 2000
        onTriggered: player.running = true
    }
}
