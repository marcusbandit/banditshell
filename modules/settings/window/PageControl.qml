import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue
import "../places.js" as Places

PageSetting {
    id: root

    property string of: ""
    property string said: Catalogue.sentence(String(root.held ?? Catalogue.show(root.row, root.value, SettingsState) ?? ""))

    readonly property bool toggles: root.row.kind === "toggle"
    readonly property var held: Catalogue.val(root.row.held, SettingsState) ?? null
    readonly property bool present: Catalogue.present(root.row, SettingsState) && Catalogue.present(root.row.group, SettingsState)

    row: Places.rowFor(root.of)
    reading: root.toggles ? "" : root.said
    visible: root.present
    enabled: root.held === null
    height: root.visible ? root.implicitHeight : 0

    trailing: Toggle {
        Accessible.name: root.label
        anchors.verticalCenter: parent.verticalCenter
        visible: root.toggles
        enabled: !root.off
        checked: root.toggles && !!root.value
        onToggled: root.set(!root.value)
    }
}
