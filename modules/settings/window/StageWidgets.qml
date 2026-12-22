pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

StagePart {
    id: root

    readonly property var cards: [["widgetMedia", "music_note", "Now playing"], ["widgetWeather", "partly_cloudy_day", "Weather"], ["widgetSystem", "memory", "System"], ["widgetLimits", "hourglass_bottom", "AI limits"], ["widgetBuildQueue", "construction", "Build queue"], ["widgetActionRuns", "play_circle", "GitHub Actions"], ["widgetReminders", "checklist", "Reminders"]].filter(c => SettingsState.v(c[0]))

    part: "widgets"
    width: 280
    height: Math.max(90, column.implicitHeight)
    x: root.stage.width - width - root.stage.inset - Appearance.padding.large
    y: root.stage.inset + Appearance.padding.large + (SettingsState.v("notifPlace") === "island" ? 0 : 90)
    presence: ["wallpaper", "arc", "launcher"].indexOf(root.stage.subject) >= 0 || !SettingsState.v("widgetsOn") ? 0 : SettingsState.v("widgetsShown") === "always" ? 1 : 0.35

    WallClock {
        id: now

        precision: WallClock.Minutes
    }

    Column {
        id: column

        width: parent.width
        spacing: Appearance.padding.normal

        Column {
            width: parent.width
            visible: SettingsState.v("widgetClock")

            Repeater {
                model: [TimeFormat.hourPart(now.date), TimeFormat.minutePart(now.date)]

                delegate: StageText {
                    required property string modelData

                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: modelData
                    font.pixelSize: Appearance.font.size.hero
                    font.weight: Font.Bold
                    lineHeight: Appearance.font.size.hero * 0.92
                    color: "white"
                }
            }

            StageText {
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: Qt.formatDateTime(now.date, "dddd d MMMM")
                color: "white"
            }
        }

        Repeater {
            model: root.cards

            delegate: SquircleRect {
                id: card

                required property var modelData

                width: column.width
                height: 60
                radius: Appearance.rounding.normal
                color: Appearance.colour.surface

                Icon {
                    id: glyph

                    x: Appearance.padding.card
                    anchors.verticalCenter: parent.verticalCenter
                    name: card.modelData[1]
                    fill: 1
                    size: Appearance.icon.large
                }

                StageText {
                    x: glyph.x + glyph.width + Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.modelData[2]
                }
            }
        }
    }
}
