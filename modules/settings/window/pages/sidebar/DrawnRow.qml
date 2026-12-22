import QtQuick
import qs.modules.settings
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

SettingsRowFrame {
    id: root

    required property string key

    property var row: Places.rowFor(root.key)
    readonly property bool flashed: SettingsView.flash?.uid === root.row.uid

    width: parent ? parent.width : 0
    card: true
    interactive: false
    label: Catalogue.labelOf(root.row)
    off: !!root.row.dis && root.row.dis(SettingsState)
    detail: root.off ? Catalogue.sentence(String(Catalogue.val(root.row.state, SettingsState) ?? "")) : ""
    changed: !root.off && SettingsState.offersReset(root.key)
    flashStamp: root.flashed ? SettingsView.flash.at : 0
    onResetAsked: SettingsState.reset(root.key)
}
