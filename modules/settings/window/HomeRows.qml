pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../places.js" as Places

Grid {
    id: root

    property real rowHeight: SettingsLook.row

    property bool parts: false

    readonly property var tiles: Places.PLACES.filter(p => root.parts || !p.part)
    readonly property real cell: (root.width - (root.columns - 1) * root.spacing) / root.columns

    signal picked(string place)

    columns: root.width < 1000 ? 1 : 2
    spacing: SettingsLook.gap

    Repeater {
        model: root.tiles

        delegate: HomeRow {
            required property var modelData

            readonly property var face: PlaceFaces.faces[modelData.id] ?? ({})

            width: root.cell
            minHeight: root.rowHeight
            place: modelData.id
            label: modelData.name
            icon: modelData.icon
            detail: face.status ?? ""
            detailColour: Appearance.colour.textDim
            on: !face.toggle || face.toggle.on
            toggle: face.toggle ?? null
            slider: face.slider ?? null
            options: face.options ?? []
            action: face.action ?? null
            onActivated: root.picked(modelData.id)
        }
    }
}
