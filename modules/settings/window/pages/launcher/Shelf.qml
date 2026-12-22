import QtQuick
import qs.modules.settings

Grid {
    id: root

    readonly property real cell: (root.width - (root.columns - 1) * root.spacing) / root.columns

    width: parent ? parent.width : 0
    columns: Math.max(1, Math.floor((root.width + root.spacing) / 210))
    spacing: SettingsLook.gap
}
