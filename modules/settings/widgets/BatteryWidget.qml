import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Column {
    id: root

    property var row: ({})

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    SettingsRowFrame {
        width: root.width
        visible: !Battery.available
        card: true
        off: true
        icon: "battery_unknown"
        label: "No battery"
        detail: "this machine runs on mains · these come back when one shows up"
    }

    SettingsRowFrame {
        id: charge

        width: root.width
        visible: Battery.available
        card: true
        joinedBelow: true
        looseBelow: health.loose
        interactive: false
        icon: Battery.icon()
        label: `${Battery.percent}% · ${Battery.state}`
        detail: Battery.timeLabel() || Battery.note
        onPointed: SettingsView.hovered = root.row
    }

    SettingsRowFrame {
        id: health

        width: root.width
        visible: Battery.available
        card: true
        joinedAbove: true
        joinedBelow: true
        looseAbove: charge.loose
        looseBelow: power.loose
        interactive: false
        icon: "health_and_safety"
        label: "Health"
        detail: Battery.healthKnown ? `${Math.round(Battery.health)}% of new${Battery.cycles > 0 ? ` · ${Battery.cycles} cycles` : ""}` : "not known yet"
        onPointed: SettingsView.hovered = root.row
    }

    SettingsRowFrame {
        id: power

        width: root.width
        visible: Battery.available
        card: true
        joinedAbove: true
        looseAbove: health.loose
        interactive: false
        icon: "electric_bolt"
        label: Battery.flow === "in" ? "Charging at" : Battery.flow === "out" ? "Drawing" : "Power"
        detail: Battery.flow === "idle" ? "idle" : `${Battery.rate.toFixed(1)} W`
        onPointed: SettingsView.hovered = root.row
    }
}
