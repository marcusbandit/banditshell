import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

Item {
    id: root

    readonly property var row: Places.rowFor("w:battery")
    readonly property bool holds: SettingsState.chargeSupported && !!SettingsState.v("chargeLimit")

    width: parent ? parent.width : 0
    height: warn.y + warn.height

    StyledText {
        id: percent

        text: `${Battery.percent}%`
        font.pixelSize: Appearance.font.size.large
        font.weight: Font.Bold
    }

    StyledText {
        x: percent.width + Appearance.padding.normal
        anchors.baseline: percent.baseline
        width: Math.max(0, (facts.visible ? facts.x - Appearance.padding.normal : root.width) - x)
        text: Catalogue.sentence([Battery.state, Battery.timeLabel() || Battery.note].filter(Boolean).join(", "))
        elide: Text.ElideRight
        color: Appearance.colour.textDim
    }

    StyledText {
        id: facts

        anchors.right: parent.right
        anchors.baseline: percent.baseline
        visible: root.width >= 480
        text: [Battery.healthKnown ? `${Math.round(Battery.health)}% health` : "", Battery.flow === "idle" ? "" : `${Battery.rate.toFixed(1)} W`].filter(Boolean).join(" · ")
        color: Appearance.colour.textDim
    }

    SquircleRect {
        id: body

        y: percent.height + 14
        width: root.width - 14
        height: 56
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        rim: 1

        SquircleRect {
            x: 5
            y: 5
            width: Math.max(height * 0.4, (body.width - 10) * Battery.percentage)
            height: parent.height - 10
            radius: Appearance.rounding.normal - 5
            color: Battery.low ? Appearance.colour.alarm : Appearance.colour.chosen
        }
    }

    SquircleRect {
        x: body.width + 4
        anchors.verticalCenter: body.verticalCenter
        width: 8
        height: 22
        pill: "object"
        color: Appearance.colour.fillStronger
    }

    BatteryMark {
        id: warn

        key: "lowWarn"
        said: `Warn at ${value}%`
        y: body.y + 5
        inset: 5
        span: body.width - 10
        reach: 46
    }

    BatteryMark {
        key: "chargeMax"
        visible: root.holds
        said: `Stop at ${value}%`
        y: body.y + 5
        inset: 5
        span: body.width - 10
        reach: 46
    }
}
