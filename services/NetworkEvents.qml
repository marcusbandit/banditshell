pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "wifilist.js" as WifiList
import "dies-with-shell.js" as DiesWithShell

Singleton {
    id: root

    signal changed

    property var stages: ({})
    property int serial: 0

    SharedService {
        id: link

        name: "networkEvents"
        owner: root
        keys: ["stages", "serial"]

        onTaken: changed => {
            if (changed.includes("serial"))
                root.changed();
        }
    }

    function note(line: string): void {
        const found = WifiList.parseDeviceStage(line);
        if (found && root.stages[found.device] !== found.stage)
            root.stages = Object.assign({}, root.stages, {
                [found.device]: found.stage
            });
    }

    Process {
        id: watcher

        running: Network.managerRunning && !Host.guest
        command: DiesWithShell.command(["nmcli", "monitor"])
        environment: ({
                LC_ALL: "C"
            })

        stdout: SplitParser {
            onRead: line => {
                root.note(line);
                settle.restart();
            }
        }

        onExited: if (Network.managerRunning && !Host.guest)
            rewatch.start()
    }

    Timer {
        id: settle

        interval: 400
        onTriggered: {
            root.serial += 1;
            root.changed();
        }
    }

    Timer {
        id: rewatch

        interval: 5000
        onTriggered: watcher.running = true
    }
}
