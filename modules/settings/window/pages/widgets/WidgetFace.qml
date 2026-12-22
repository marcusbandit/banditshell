pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Item {
    id: root

    property string widget: ""
    property color ink: Appearance.colour.text
    property real most: 1

    readonly property color dim: Qt.alpha(root.ink, 0.6)
    readonly property color faint: Qt.alpha(root.ink, 0.22)
    readonly property real fit: made.item ? Math.min(root.most, root.width / Math.max(1, made.item.implicitWidth), root.height / Math.max(1, made.item.implicitHeight)) : 1
    readonly property var faces: ({
            clock,
            weather,
            media,
            system,
            limits,
            builds,
            actions,
            reminders
        })

    Loader {
        id: made

        anchors.centerIn: parent
        scale: root.fit
        sourceComponent: root.faces[root.widget] ?? null
    }

    component Words: StyledText {
        Accessible.ignored: true
        color: root.ink
    }

    component Line: SquircleRect {
        id: bar

        property real share: 1

        implicitWidth: 100
        implicitHeight: 6
        pill: "place"
        color: root.faint

        SquircleRect {
            width: parent.width * bar.share
            height: parent.height
            pill: "place"
            color: root.ink
            visible: bar.share < 1
        }
    }

    component Listed: Column {
        id: listed

        property var entries: []
        property string mark: ""

        spacing: 14

        Repeater {
            model: listed.entries

            delegate: Item {
                id: entry

                required property var modelData

                implicitWidth: 190
                implicitHeight: 34

                Icon {
                    id: sign

                    anchors.verticalCenter: parent.verticalCenter
                    name: listed.mark
                    size: 24
                    fill: 1
                    color: root.ink
                }

                Words {
                    x: sign.width + 12
                    text: entry.modelData[0]
                }

                Words {
                    anchors.right: parent.right
                    text: entry.modelData[1]
                    color: root.dim
                }

                Line {
                    x: sign.width + 12
                    y: parent.height - height
                    width: parent.width - x
                    share: entry.modelData[2]
                }
            }
        }
    }

    WallClock {
        id: now

        precision: WallClock.Minutes
        enabled: root.widget === "clock" && root.visible
    }

    Component {
        id: clock

        Column {
            spacing: -Math.round(Appearance.font.size.hero * 0.3)

            Words {
                text: SettingsState.minuteText(now.hours * 60).split(":")[0]
                font.family: Appearance.font.lock
                font.pixelSize: Appearance.font.size.hero
                font.weight: Font.Bold
            }

            Words {
                text: String(now.minutes).padStart(2, "0")
                font.family: Appearance.font.lock
                font.pixelSize: Appearance.font.size.hero
                font.weight: Font.Bold
                color: Qt.alpha(root.ink, 0.72)
            }
        }
    }

    Component {
        id: weather

        Row {
            spacing: 16

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: Weather.temperature ? Weather.icon : "partly_cloudy_day"
                size: 52
                fill: 1
                color: root.ink
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                Words {
                    text: Weather.temperature || (SettingsState.v("weatherUnits") === "imperial" ? "64°" : "18°")
                    font.family: Appearance.font.lock
                    font.pixelSize: Appearance.font.size.display
                    font.weight: Font.DemiBold
                }

                Line {
                    width: 88
                }
            }
        }
    }

    Component {
        id: media

        Column {
            spacing: 14

            Row {
                spacing: 14

                SquircleRect {
                    width: 68
                    height: 68
                    radius: 12
                    color: root.faint

                    Icon {
                        anchors.centerIn: parent
                        name: "music_note"
                        size: 32
                        fill: 1
                        color: root.ink
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    Words {
                        text: "Example Song"
                        font.weight: Font.DemiBold
                    }

                    Words {
                        text: "Example Band"
                        color: root.dim
                    }
                }
            }

            Line {
                width: parent.width
                share: 0.4
            }
        }
    }

    Component {
        id: system

        Row {
            spacing: 18

            Repeater {
                model: [["CPU", "24%", [0.3, 0.42, 0.35, 0.7, 0.5, 0.38, 0.3]], ["GPU", "61%", [0.5, 0.45, 0.7, 0.8, 0.62, 0.9, 0.75]], ["RAM", "48%", [0.52, 0.52, 0.55, 0.56, 0.6, 0.6, 0.6]]]

                delegate: Column {
                    id: meter

                    required property var modelData

                    Words {
                        text: meter.modelData[0]
                        color: root.dim
                    }

                    Words {
                        text: meter.modelData[1]
                        font.weight: Font.DemiBold
                    }

                    Row {
                        spacing: 2

                        Repeater {
                            model: meter.modelData[2]

                            delegate: Item {
                                id: past

                                required property real modelData

                                width: 6
                                height: 42

                                SquircleRect {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: parent.height * past.modelData
                                    radius: 1
                                    color: root.dim
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: limits

        Listed {
            mark: "speed"
            entries: [["Claude", "62%", 0.62], ["Codex", "28%", 0.28]]
        }
    }

    Component {
        id: builds

        Listed {
            mark: "construction"
            entries: [["app", "2 min", 0.7], ["site", "6 min", 0.15]]
        }
    }

    Component {
        id: actions

        Listed {
            mark: "play_circle"
            entries: [["Tests", "1 min", 0.8], ["Release", "4 min", 0.35]]
        }
    }

    Component {
        id: reminders

        Column {
            spacing: 14

            Repeater {
                model: [[540, "Water the plants"], [870, "Call Sam back"]]

                delegate: Row {
                    id: reminder

                    required property var modelData

                    spacing: 12

                    Icon {
                        name: "alarm"
                        size: 24
                        fill: 1
                        color: root.ink
                    }

                    Column {
                        Words {
                            text: SettingsState.minuteText(reminder.modelData[0])
                            font.weight: Font.DemiBold
                        }

                        Words {
                            text: reminder.modelData[1]
                            color: root.dim
                        }
                    }
                }
            }
        }
    }
}
