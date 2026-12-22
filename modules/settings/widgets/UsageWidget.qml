import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Column {
    id: root

    property var row: ({})

    readonly property real rail: Appearance.sizes.sliderHeight
    readonly property real peak: SettingsState.usageApps.length ? SettingsState.usageApps[0].ms : 1

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    StyledText {
        id: widest

        Accessible.ignored: true

        visible: false
        text: "00 h 00 min"
    }

    SettingsRowFrame {
        id: today

        width: root.width
        card: true
        joinedBelow: empty.visible || counted.count > 0
        looseBelow: empty.visible ? empty.loose : counted.count > 0 && (counted.itemAt(0)?.loose ?? false)
        interactive: false
        icon: "hourglass_empty"
        label: `${SettingsState.usedLabel} in front of the screen today`
        detail: "counted only while you are active"
        onPointed: SettingsView.hovered = root.row
    }

    SettingsRowFrame {
        id: empty

        width: root.width
        visible: SettingsState.usageApps.length === 0
        card: true
        joinedAbove: true
        looseAbove: today.loose
        interactive: false
        icon: "apps"
        label: "No apps counted yet"
        detail: "they show up here as you use them"
        onPointed: SettingsView.hovered = root.row
    }

    Repeater {
        id: counted

        model: SettingsState.usageApps

        delegate: SettingsRowFrame {
            id: app

            required property var modelData
            required property int index

            width: root.width
            card: true
            joinedAbove: true
            joinedBelow: app.index < counted.count - 1
            looseAbove: app.index > 0 ? (counted.itemAt(app.index - 1)?.loose ?? false) : today.loose
            looseBelow: app.index < counted.count - 1 && (counted.itemAt(app.index + 1)?.loose ?? false)
            interactive: false
            label: Apps.nameFor(app.modelData.appClass) || app.modelData.appClass
            lead: mark
            under: bar
            onPointed: SettingsView.hovered = root.row

            Component {
                id: mark

                AppMark {
                    spec: AppIcons.markFor(app.modelData.appClass, "colour")
                    fallback: "apps"
                    color: Appearance.colour.textDim
                }
            }

            Component {
                id: bar

                Item {
                    implicitHeight: root.rail * 2

                    SquircleRect {
                        y: root.rail
                        width: parent.width
                        height: root.rail
                        pill: "place"
                        color: Appearance.colour.fill

                        SquircleRect {
                            width: parent.width * (app.modelData?.ms ?? 0) / root.peak
                            height: parent.height
                            pill: "place"
                            color: Appearance.colour.textDim
                        }
                    }
                }
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: widest.implicitWidth
                horizontalAlignment: Text.AlignRight
                text: SettingsState.minutesLabel(app.modelData?.minutes ?? 0)
                color: Appearance.colour.textDim
            }
        }
    }
}
