import QtQuick
import qs.modules.settings
import "../catalogue.js" as Catalogue

PageControl {
    id: root

    readonly property var options: Catalogue.options(root.row, SettingsState)

    SettingsSegments {
        Accessible.name: root.label
        width: parent.width
        options: root.options.map(o => o[1])
        current: root.options.findIndex(o => Catalogue.same(o[0], root.value))
        onPicked: index => root.set(root.options[index][0])
    }
}
