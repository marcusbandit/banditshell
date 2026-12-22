import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.widgets
import qs.modules.settings.window
import "../../places.js" as Places

Column {
    id: root

    required property var place

    spacing: Appearance.padding.small

    PageRows {
        width: root.width
        refs: ["bt"]
    }

    DevicesWidget {
        width: root.width
        row: Places.rowFor("w:devices")
    }

    PageRows {
        width: root.width
        refs: ["btVisible", "btPairable"]
    }
}
