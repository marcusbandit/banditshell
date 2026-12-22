pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings

Column {
    id: root

    required property var place

    readonly property var sections: root.place.sections.filter(s => !s.needs || s.needs(SettingsState))

    SettingsRows {
        width: root.width
        rows: root.place.rows
    }

    Item {
        width: 1
        height: root.sections.length ? Appearance.padding.small : 0
    }

    Repeater {
        model: root.sections

        delegate: PlaceSection {
            required property var modelData

            width: root.width
            section: modelData
            place: root.place.id
            title: root.sections.length === 1 ? "" : modelData.title
        }
    }
}
