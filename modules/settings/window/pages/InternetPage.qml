import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.widgets
import qs.modules.settings.window
import qs.modules.settings.window.pages.internet
import "../../places.js" as Places

Column {
    id: root

    required property var place

    readonly property bool managed: SettingsState.networkMissing === ""

    spacing: Appearance.padding.small

    PageRows {
        width: root.width
        refs: ["w:networkManager"]
    }

    Column {
        width: root.width
        visible: root.managed
        spacing: 2

        Route {
            width: root.width
            joinedBottom: true
        }

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["wifi", "netCheck"]
        }
    }

    NetsWidget {
        width: root.width
        visible: root.managed
        row: Places.rowFor("w:nets")
        besideRoute: true
    }

    PageRows {
        width: root.width
        refs: ["autoJoin", "wired"]
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Hotspot"
    }

    PageGroup {
        width: root.width
        visible: root.managed
        title: "VPN"

        TunnelsWidget {
            width: root.width
            row: Places.rowFor("w:tunnels")
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "More Wi-Fi"
    }
}
