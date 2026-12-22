pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "restore.js" as Restore

Singleton {
    id: root

    readonly property var compositorSync: CompositorSync

    function run(act: string, row: var, from: Item): void {
        switch (act) {
        case "testNotif":
            Quickshell.execDetached(["notify-send", "-a", "banditshell", "-i", "chat", "a test", `stays ${Math.round(Config.values.notifications.timeout / 1000)} s, like the rest`]);
            return;
        case "forgetHabit":
            Apps.forgetHabits();
            return SettingsView.drop("launcher forgot what you use · a to z again", "history");
        case "clearClip":
            {
                Clipboard.clear();
                return SettingsView.drop("clipboard cleared", "delete_sweep", {
                    label: "undo",
                    run: () => {
                        Clipboard.restore();
                        SettingsView.drop("put back", "undo");
                    }
                });
            }
        case "importClipse":
            {
                const waiting = Clipboard.clipseWaiting;
                Clipboard.importFromClipse();
                return SettingsView.drop(waiting ? `clipse’s history is over · ${waiting} entries` : "clipse had nothing to bring over", "move_to_inbox");
            }
        case "installCutout":
            return Wallpaper.installCutout();
        case "aiCheck":
            return SettingsState.checkAssistant();
        case "aiAccount":
            return SettingsState.toggleAssistantAccount();
        case "tour":
            return Panels.open("tour", {
                screen: Settings.screenName
            });
        case "lockNow":
            return SessionControl.requestLock();
        case "reload":
            return SettingsState.reloadShell();
        case "rules":
            if (!Host.ask("files.installRules", [], true))
                Files.installRules();
            return SettingsView.drop("window rules read again", "rule");
        case "reread":
            Host.ask("compositor.refresh", [], true);
            CompositorSync.refresh();
            return SettingsView.drop(`read hyprland again · rounding ${Math.round(Compositor.rounding)} · gaps ${Compositor.gapsOut}`, "sync");
        case "previewReveal":
            {
                const at = from.mapToItem(null, from.width / 2, from.height / 2);
                const x = at.x / Math.max(1, from.Window.width);
                const y = at.y / Math.max(1, from.Window.height);
                const screens = SettingsState.v("wallTarget") === "everywhere" ? Quickshell.screens.map(s => s.name) : [Settings.screenName];
                for (const name of screens)
                    Wallpaper.replayOn(name, x, y);
                return;
            }
        case "nightSchedule":
            return SettingsView.go("light");
        case "exportCfg":
            return root.exportSettings();
        case "importCfg":
            return SettingsView.openPin("restore", "", "Restore settings");
        }
        console.warn(`SettingsActions: nothing knows how to ${act}`);
    }

    function stamp(): string {
        return Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmm");
    }

    function exportSettings(): void {
        const dir = UserFolders.documents;
        const file = `${dir}/banditshell-settings-${root.stamp()}.json`;
        exporter.path = file;
        exporter.setText(JSON.stringify(Restore.exportable(Config.tree, SettingsState.planned), null, 4) + "\n");
    }

    FileView {
        id: exporter

        printErrors: false
        onSaved: SettingsView.drop(`settings saved to ${exporter.path.replace(Quickshell.env("HOME"), "~")}`, "upload")
        onSaveFailed: SettingsView.drop("could not write the copy", "error")
    }
}
