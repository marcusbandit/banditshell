import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window

PagePane {
    id: root

    Column {
        width: parent.width
        spacing: 16

        WeekGrid {
            width: parent.width
            height: 104
        }

        PageControl {
            key: "weekNumbers"
        }

        PageSegments {
            key: "firstDay"
            said: ""
        }
    }
}
