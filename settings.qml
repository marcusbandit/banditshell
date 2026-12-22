//@ pragma Env BANDITSHELL_APP = settings
//@ pragma AppId banditshell.settings
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.modules.settings
import qs.services
import "modules/settings/places.js" as Places

ShellRoot {
    id: root

    readonly property var actions: SettingsActions

    readonly property bool settled: !Config.saving && !SettingsState.saving && !Host.busy
    property int waited: 0

    property string asked: "open"

    function go(key: string): string {
        if (key.startsWith("workshop:")) {
            SettingsView.drawing = key.slice(9);
            Settings.openAt("", "windows", "w:winLayouts");
            return `open at ${key}`;
        }
        const found = key ? Places.resolve(key) : null;
        if (key && !found)
            return `no such page: ${key} (have: ${Places.names().join(", ")}, or any setting's key)`;
        Settings.openAt("", found?.place ?? "", key);
        return key ? `open at ${key}` : "open";
    }

    function opened(): void {
        SettingsState.wake();
        Host.rejoin();
    }

    function closed(): void {
        root.waited = 0;
        SettingsView.unpin();
        SettingsView.query = "";
        SettingsState.closed();
        Config.flush();
        Host.leave();
    }

    Component.onCompleted: {
        const at = Quickshell.env("BANDITSHELL_SETTINGS_AT");
        if (at && !Settings.resumed)
            root.asked = root.go(at);
        SettingsState.wake();
    }

    Connections {
        target: Settings

        function onOpenChanged(): void {
            if (Settings.open)
                root.opened();
            else
                root.closed();
        }
    }

    LazyLoader {
        id: loader

        active: Settings.open
        source: Qt.resolvedUrl("modules/settings/window/SettingsWindow.qml")
    }

    Binding {
        target: Settings
        property: "screenName"
        value: loader.item?.screen?.name ?? Quickshell.screens[0]?.name ?? ""
    }

    Binding {
        target: Settings
        property: "active"
        value: loader.item?.contentItem?.Window.active ?? false
    }

    Timer {
        interval: 250
        repeat: true
        running: !Settings.open

        onTriggered: {
            root.waited += 1;
            if (root.waited >= (SettingsState.working ? 300 : 40) || (root.waited >= 4 && root.settled))
                Qt.quit();
        }
    }

    IpcHandler {
        target: "settingsApp"

        function open(page: string): string {
            return root.go(page);
        }

        function asked(): string {
            return root.asked;
        }

        function toggle(): string {
            Settings.toggle("");
            return Settings.open ? "open" : "closed";
        }

        function close(): string {
            Settings.hide();
            return "closed";
        }

        function page(key: string): string {
            return key ? root.go(key) : Settings.page;
        }

        function status(): string {
            return `open=${Settings.open} page=${Settings.page} from=${Quickshell.shellDir}`;
        }
    }
}
