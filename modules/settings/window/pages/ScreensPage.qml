import QtQuick
import qs.config
import qs.modules.settings.window
import qs.modules.settings.window.pages.screens

Column {
    id: root

    required property var place

    spacing: Appearance.padding.small

    Desk {
        width: root.width
    }

    PageFold {
        width: root.width
        home: root.place
        named: "This screen"
    }

    Brightness {
        width: root.width
    }

    NightLight {
        width: root.width
    }

    PageFold {
        width: root.width
        home: root.place
        named: "More night light"
    }
}
