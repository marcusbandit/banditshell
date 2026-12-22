import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window

PagePane {
    id: root

    readonly property var now: new Date(SettingsState.tick)

    Column {
        width: parent.width
        spacing: 16

        Item {
            width: parent.width
            height: 104

            StyledText {
                id: time

                text: TimeFormat.time(root.now, false)
                font.pixelSize: Appearance.font.size.display
                font.weight: Font.Bold
            }

            StyledText {
                y: time.height + 4
                width: parent.width
                text: TimeFormat.dateText(root.now, "headline")
                elide: Text.ElideRight
                color: Appearance.colour.textDim
            }
        }

        PageControl {
            key: "clock24"
        }

        PageSegments {
            key: "dateFormat"
            said: ""
        }
    }
}
