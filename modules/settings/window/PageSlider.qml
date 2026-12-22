import QtQuick
import qs.modules.settings
import "../catalogue.js" as Catalogue

PageControl {
    id: root

    SettingsTrack {
        Accessible.name: root.label
        width: parent.width
        from: Catalogue.val(root.row.min, SettingsState)
        to: Catalogue.val(root.row.max, SettingsState)
        step: root.row.step ?? 1
        value: Number(root.value) || 0
        onMoved: value => root.set(value)
    }
}
