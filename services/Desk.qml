pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property var screens: ({})

    signal arranged(string screen, var spots)

    function tell(screen: string, seen: var): void {
        if (JSON.stringify(root.screens[screen] ?? null) === JSON.stringify(seen))
            return;
        root.screens = Object.assign({}, root.screens, {
            [screen]: seen
        });
    }

    function arrange(screen: string, spots: var): void {
        if (!link.ask("arrange", [screen, spots], true))
            root.arranged(screen, spots);
    }

    SharedService {
        id: link

        name: "desk"
        owner: root
        acts: ["arrange"]
        keys: ["screens"]
    }
}
