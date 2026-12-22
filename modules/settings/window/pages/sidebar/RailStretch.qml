import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property bool first: false
    property bool last: false
    property real rail: 52
    property alias art: drawn.sourceComponent
    default property alias content: rows.data

    readonly property bool on: SettingsState.v("sidebar")
    readonly property real gap: Appearance.padding.large

    width: parent ? parent.width : 0
    height: rows.height + (root.last ? 0 : root.gap)

    SquircleRect {
        width: root.rail
        height: root.height
        radius: 0
        topLeftRadius: root.first ? Appearance.rounding.normal : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.last ? Appearance.rounding.normal : 0
        bottomRightRadius: bottomLeftRadius
        color: Appearance.colour.fillStrong
        opacity: root.on ? 1 : 0.4
    }

    Loader {
        id: drawn

        width: root.rail
        height: rows.height
        opacity: root.on ? 1 : 0.4
    }

    Column {
        id: rows

        x: root.rail + root.gap
        width: root.width - x
        spacing: 2
    }
}
