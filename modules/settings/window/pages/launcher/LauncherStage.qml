pragma Singleton

import QtQuick
import Quickshell
import qs.modules.settings
import "scenes.js" as Scenes
import "../../../places.js" as Places

Singleton {
    id: root

    property string pointed: "open"
    property string tab: Scenes.TABS[0]

    readonly property var tabRows: Places.PLACE_BY_ID.launcher.sections.find(s => s.title === root.tab).rows
    readonly property bool list: SettingsState.v("concept") === "list"

    function pick(tab: string): void {
        root.tab = tab;
        root.pointed = "results";
    }

    function follow(): void {
        const open = SettingsView.openSections;
        const to = Scenes.openTab(open, "launcher", root.tab);
        if (!Scenes.TABS.some(tab => open[`launcher/${tab}`]))
            return;
        root.pick(to);
        for (const tab of Scenes.TABS)
            SettingsView.setSection("launcher", tab, false);
    }
}
