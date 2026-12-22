pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "places.js" as Places

Scope {
    id: root

    function meet(body: string): void {
        if (Host.knows(body))
            return;
        SettingsState.share();
        Host.meet(body);
    }

    IpcHandler {
        target: "settings"

        function toggle(): string {
            Settings.toggle("");
            return Settings.open ? "closing" : "opening";
        }

        function open(page: string, screen: string): string {
            const found = page ? Places.resolve(page) : null;
            if (page && !found)
                return `no such page: ${page} (have: ${Places.names().join(", ")}, or any setting's key)`;
            Settings.openAt(screen, found?.place ?? "", page);
            return page ? `open at ${page}` : "open";
        }

        function close(): string {
            Settings.hide();
            return "closed";
        }

        function page(key: string): string {
            return open(key, "");
        }

        function status(): string {
            return `open=${Settings.open}`;
        }

        function attach(pid: int): string {
            SettingsState.share();
            return Host.attach(pid);
        }

        function detach(pid: int): void {
            Host.detach(pid);
        }

        function write(key: string, body: string): string {
            root.meet(body);
            return SettingsState.receive(key, body);
        }

        function act(name: string, body: string): string {
            root.meet(body);
            return Host.act(name, body);
        }
    }
}
