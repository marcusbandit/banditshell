import QtQuick
import qs.modules.settings
import "../places.js" as Places

SettingsRows {
    id: root

    property var refs: []

    rows: root.refs.map(Places.rowFor)
}
