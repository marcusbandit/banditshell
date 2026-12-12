pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

ShellRoot {
    Component.onCompleted: {
        Diablo.app = true;
        Diablo.restore();
        Diablo.shown = true;
    }

    LazyLoader {
        active: Diablo.shown
        source: Qt.resolvedUrl("modules/launcher/sources/DiabloWindow.qml")
    }

    Timer {
        interval: 500
        running: Diablo.app && !Diablo.shown && !Diablo.waiting
        onTriggered: Qt.quit()
    }

    IpcHandler {
        target: "diablo"

        function open(handed: string): void {
            Diablo.pickUp(handed);
        }

        function close(): void {
            Diablo.hideWindow();
        }

        function status(): string {
            return `open=${Diablo.shown} from=${Quickshell.shellDir}`;
        }
    }
}
