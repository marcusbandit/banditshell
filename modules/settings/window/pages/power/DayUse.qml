pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../../../places.js" as Places

Item {
    id: root

    readonly property var row: Places.rowFor("w:usage")
    readonly property real cap: Number(SettingsState.v("capHours")) * 60
    readonly property bool over: SettingsState.usedMinutes > root.cap
    readonly property int hour: new Date(SettingsState.tick).getHours()

    width: parent ? parent.width : 0
    height: apps.visible ? apps.y + apps.height : bars.y + bars.height + 28

    StyledText {
        id: used

        text: SettingsState.usedLabel
        font.pixelSize: Appearance.font.size.large
        font.weight: Font.Bold
        color: root.over ? Appearance.colour.alarm : Appearance.colour.text
    }

    StyledText {
        anchors.right: parent.right
        anchors.baseline: used.baseline
        text: "Today"
        color: Appearance.colour.textDim
    }

    Row {
        id: bars

        y: used.height + 16
        width: root.width
        height: 88
        spacing: 3

        Repeater {
            model: 24

            delegate: Item {
                id: slot

                required property int index

                readonly property real share: (SettingsState.usageHours[slot.index] ?? 0) / 60

                width: (bars.width - bars.spacing * 23) / 24
                height: bars.height

                SquircleRect {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: slot.index > root.hour ? 3 : parent.height
                    radius: Math.min(4, width / 2)
                    color: Appearance.colour.fill
                }

                SquircleRect {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(3, parent.height * slot.share)
                    visible: slot.share > 0
                    radius: Math.min(4, width / 2)
                    color: Appearance.colour.chosen
                }
            }
        }
    }

    Repeater {
        model: [0, 6, 12, 18]

        delegate: StyledText {
            required property int modelData

            x: modelData * (bars.width + bars.spacing) / 24
            y: bars.y + bars.height + 6
            text: TimeFormat.clock(modelData, 0)
            color: Appearance.colour.textFaint
        }
    }

    Column {
        id: apps

        y: bars.y + bars.height + 44
        width: root.width
        visible: SettingsState.usageApps.length > 0
        spacing: 10

        Repeater {
            model: SettingsState.usageApps.slice(0, 4)

            delegate: Item {
                id: app

                required property var modelData

                width: apps.width
                height: 28

                AppMark {
                    id: mark

                    anchors.verticalCenter: parent.verticalCenter
                    spec: DesktopIndex.markFor(app.modelData.appClass)
                    fallback: "apps"
                    size: 24
                    color: Appearance.colour.textDim
                }

                StyledText {
                    id: name

                    x: 36
                    width: Math.min(150, root.width * 0.3)
                    anchors.verticalCenter: parent.verticalCenter
                    text: Apps.nameFor(app.modelData.appClass) || app.modelData.appClass
                    elide: Text.ElideRight
                }

                SquircleRect {
                    x: name.x + name.width + 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(6, (root.width - x - 124) * app.modelData.ms / Math.max(1, SettingsState.usageApps[0].ms))
                    height: 6
                    pill: "object"
                    color: Appearance.colour.textDim
                }

                StyledText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: SettingsState.minutesLabel(app.modelData.minutes)
                    color: Appearance.colour.textDim
                }
            }
        }
    }
}
