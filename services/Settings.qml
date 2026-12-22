pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    readonly property string appId: "banditshell.settings"

    property bool open: Host.app > 0
    property string screenName: ""
    property string page: "home"
    property string reveal: ""
    property bool active: false

    property bool resumed: false

    signal summoned(string screen)

    function show(screen: string, which: string): void {
        root.openAt(screen, which, "");
    }

    function openAt(screen: string, page: string, row: string): void {
        if (!Host.guest) {
            root.summoned(screen || (Quickshell.screens[0]?.name ?? ""));
            root.command(["open", row || page]);
            return;
        }
        if (page)
            root.page = page;
        root.reveal = row ?? "";
        const raise = root.open;
        root.open = true;
        if (raise)
            Hypr.focusApp(root.appId);
    }

    function toggle(screen: string): void {
        if (!Host.guest) {
            if (!root.open)
                root.summoned(screen || (Quickshell.screens[0]?.name ?? ""));
            root.command(["toggle"]);
        } else if (root.open && root.active) {
            root.hide();
        } else {
            root.openAt("", "", "");
        }
    }

    function hide(): void {
        if (Host.guest)
            root.open = false;
        else if (root.open)
            root.command(["close"]);
    }

    function command(words: var): void {
        Config.flush();
        Quickshell.execDetached([`${Quickshell.shellDir}/cli/banditshell`, "settings", ...words.filter(word => word)]);
    }

    function remember(): void {
        if (Host.guest)
            Relaunch.keep("settings", {
                process: Quickshell.processId,
                open: root.open,
                page: root.page
            });
    }

    onOpenChanged: root.remember()
    onPageChanged: root.remember()

    Component.onCompleted: {
        Panels.claim("settings", {
            open: args => root.openAt(args.screen ?? "", args.page ?? "", args.row ?? ""),
            toggle: args => root.toggle(args.screen ?? ""),
            isOpen: () => root.open
        });
        if (!Host.guest)
            return;
        const was = Relaunch.recall("settings");
        root.resumed = was?.process === Quickshell.processId;
        if (was?.page)
            root.page = was.page;
        root.open = !root.resumed || was.open;
        root.remember();
    }
}
