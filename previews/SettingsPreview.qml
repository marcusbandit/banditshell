import QtQuick
import Quickshell
import qs.modules.settings.window
import qs.services
import "../modules/settings/places.js" as Places

ShellRoot {
    id: root

    readonly property var size: (Quickshell.env("SETTINGS_PREVIEW") || "1440x900").split("x").map(Number)

    Component.onCompleted: {
        const page = Quickshell.env("SETTINGS_PAGE");
        const found = page ? Places.resolve(page) : null;
        Settings.openAt("", found?.place ?? "", page);
    }

    SettingsWindow {
        title: "banditshell-settingspreview"
        implicitWidth: root.size[0]
        implicitHeight: root.size[1]
    }
}
