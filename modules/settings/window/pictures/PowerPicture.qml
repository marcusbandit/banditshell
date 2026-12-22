pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../pages/power"
import "../pages/power/away.js" as Away
import "../../catalogue.js" as Catalogue
import "../../durations.js" as Durations

Item {
    id: root

    required property ScreenMap map
    required property string shown

    readonly property real unit: root.map.unit
    readonly property real side: root.map.across * 0.05
    readonly property real strip: Math.max(28, root.unit * 15)
    readonly property color ink: Appearance.colour.text
    readonly property bool greyed: !!SettingsState.v("greyCap") && SettingsState.usedMinutes >= Number(SettingsState.v("capHours")) * 60

    readonly property var modes: ({
            saver: "energy_savings_leaf",
            balanced: "balance",
            fast: "speed"
        })

    readonly property var stages: [["lock", "idleLock", "lock"], ["screensOff", "idleOff", "desktop_access_disabled"], ["sleep", "idleSuspend", "bedtime"]].filter(s => Catalogue.present(Catalogue.ROW_BY_KEY[s[1]], SettingsState)).map(s => ({
                key: s[1],
                icon: s[2],
                minutes: Durations.minutesFromChoice(SettingsState.idleHandled ? SettingsState.idleTime(s[0]) : SettingsState.v(s[1]))
            }))

    readonly property string scene: {
        if (root.map.recent === "idleOff")
            return "dark";
        if (root.map.recent === "idleSuspend")
            return "asleep";
        return "";
    }

    component Even: Follow {
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    component Panel: SquircleRect {
        radius: Math.max(8, root.unit * 3)
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 1
    }

    LockSample {
        anchors.fill: parent
        radius: root.map.corner
        screen: root.map.screen
        lift: stacked ? root.unit * 7 : root.unit * 2
    }

    Rectangle {
        anchors.fill: parent
        color: SettingsLook.inkOn("white")
        opacity: gone.value
        visible: opacity > 0

        Even {
            id: gone

            target: root.scene ? 0.94 : 0
            speed: Appearance.animation.revealSpeed
        }

        Icon {
            anchors.centerIn: parent
            name: root.scene === "asleep" ? "bedtime" : "desktop_access_disabled"
            fill: 1
            size: Math.max(28, root.unit * 22)
            color: SettingsLook.inkOn("black")
        }
    }

    Row {
        id: top

        x: root.side
        y: root.unit * 6
        spacing: root.map.gap

        Panel {
            visible: SettingsState.profileChoices.length > 0
            width: root.strip
            height: root.strip

            Icon {
                anchors.centerIn: parent
                name: root.modes[SettingsState.v("profile")] ?? "bolt"
                fill: 1
                size: root.strip * 0.6
                color: root.ink
            }
        }

        Panel {
            id: cell

            visible: SettingsState.hasBattery
            width: root.strip * 2.6
            height: root.strip

            SquircleRect {
                id: shell

                x: root.strip * 0.2
                y: root.strip * 0.24
                width: parent.width - x * 2 - root.unit * 1.4
                height: parent.height - y * 2
                radius: root.unit * 2
                color: Appearance.colour.fill
                rim: 1

                readonly property real room: width - 4

                SquircleRect {
                    x: 2
                    y: 2
                    width: Math.max(height * 0.4, shell.room * Battery.percentage)
                    height: parent.height - 4
                    radius: Math.max(1, shell.radius - 2)
                    color: Battery.low ? Appearance.colour.alarm : root.ink
                }

                Repeater {
                    model: [
                        {
                            key: "lowWarn",
                            on: true
                        },
                        {
                            key: "chargeMax",
                            on: SettingsState.chargeSupported && !!SettingsState.v("chargeLimit")
                        }
                    ]

                    delegate: SquircleRect {
                        id: mark

                        required property var modelData

                        visible: mark.modelData.on
                        x: 2 + shell.room * placed.value / 100 - width / 2
                        y: -root.unit * 1.6
                        width: Math.max(2, root.unit * 0.7)
                        height: shell.height + root.unit * 3.2
                        pill: "object"
                        color: Appearance.colour.textDim

                        Even {
                            id: placed

                            target: Number(SettingsState.v(mark.modelData.key)) || 0
                        }
                    }
                }
            }

            SquircleRect {
                x: shell.x + shell.width + root.unit * 0.5
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(2, root.unit * 0.9)
                height: shell.height * 0.4
                pill: "object"
                color: Appearance.colour.textDim
            }
        }
    }

    Panel {
        id: day

        x: root.width - root.side - width
        y: top.y
        width: root.map.across * 0.3
        height: root.strip

        Icon {
            id: glass

            x: root.strip * 0.24
            anchors.verticalCenter: parent.verticalCenter
            name: "hourglass_bottom"
            fill: 1
            size: root.strip * 0.5
            color: root.ink
        }

        SquircleRect {
            id: used

            x: glass.x + glass.width + root.strip * 0.2
            anchors.verticalCenter: parent.verticalCenter
            width: day.width - x - root.strip * 0.24 - cap.width
            height: Math.max(4, root.unit * 2.4)
            pill: "object"
            color: Appearance.colour.fillStronger

            SquircleRect {
                width: Math.max(height, parent.width * Math.min(1, spent.value))
                height: parent.height
                pill: "object"
                color: spent.value > 1 ? Appearance.colour.alarm : root.ink

                Even {
                    id: spent

                    target: SettingsState.usedMinutes / Math.max(1, Number(SettingsState.v("capHours")) * 60)
                }
            }
        }

        Item {
            id: cap

            anchors.right: parent.right
            anchors.rightMargin: root.strip * 0.24
            width: root.strip * 0.85
            height: parent.height

            MapText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                room: parent.width * 0.85
                tall: parent.height * 0.6
                text: `${SettingsState.v("capHours")} h`
                ink: root.greyed ? Appearance.colour.textFaint : root.ink
            }
        }
    }

    Panel {
        id: line

        x: root.side
        y: root.height - height - root.unit * 6
        width: root.width - root.side * 2
        height: root.strip * 1.25

        readonly property real knob: height * 0.62
        readonly property real inset: height * 0.22
        readonly property real travel: width - inset * 2 - knob

        SquircleRect {
            x: line.inset + line.knob / 2
            anchors.verticalCenter: parent.verticalCenter
            width: line.travel
            height: Math.max(2, root.unit * 0.9)
            pill: "object"
            color: Appearance.colour.fillStronger
        }

        Repeater {
            model: root.stages.length

            delegate: SquircleRect {
                id: stop

                required property int index

                readonly property var stage: root.stages[stop.index]
                readonly property bool set: (stop.stage?.minutes ?? 0) > 0

                x: line.inset + (line.travel - (root.stages.length - 1) * line.knob * 1.08) * where.value + stop.index * line.knob * 1.08
                y: (line.height - height) / 2
                width: line.knob
                height: line.knob
                radius: Math.max(6, root.unit * 2.4)
                color: stop.set ? Appearance.colour.chosen : Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.text, 0.16)

                Even {
                    id: where

                    target: Away.shareOf(stop.stage?.minutes ?? 0)
                }

                Icon {
                    anchors.centerIn: parent
                    name: stop.stage?.icon ?? ""
                    fill: 1
                    size: line.knob * 0.62
                    color: stop.set ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.textDim
                }
            }
        }
    }

    RecentFact {
        anchors.horizontalCenter: parent.horizontalCenter
        y: line.y - height - root.unit * 3
        map: root.map
        drawn: ["idleLock", "idleOff", "idleSuspend", "lockBlur", "lockDim", "lockDesat", "lockClock", "capHours", "lowWarn"].concat(root.map.recent === "chargeMax" && SettingsState.v("chargeLimit") ? ["chargeMax"] : [])
    }
}
