import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue

PagePane {
    id: root

    property string key: ""
    property string icon: ""
    property string named: control.label

    readonly property var row: Catalogue.ROW_BY_KEY[root.key]
    readonly property var gone: Catalogue.val(root.row.unavailable, SettingsState) ?? []
    readonly property var options: Catalogue.options(root.row, SettingsState).filter(o => !root.gone.includes(o[0]))

    PageControl {
        id: control

        key: root.key
        headed: false

        Icon {
            name: root.icon
            fill: 1
            size: 32
        }

        StyledText {
            y: 44
            width: control.width
            text: root.named
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }

        SettingsButton {
            id: choice

            y: 78
            text: control.said
            onClicked: SettingsView.askMenu(choice, root.options.map(o => ({
                            icon: "radio_button_unchecked",
                            label: o[1],
                            run: () => control.set(o[0])
                        })), root.options.findIndex(o => Catalogue.same(o[0], control.value)))
        }
    }
}
