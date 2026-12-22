pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.sidebar

Column {
    id: root

    property var place: null

    readonly property string glance: SettingsState.v("sbGlance")
    readonly property real rail: grown.value

    topPadding: Appearance.padding.small

    Follow {
        id: grown

        target: Math.round(SettingsState.v("railWidth") * 2 * (root.glance === "wide" ? 1.5 : 1))
        speed: Appearance.animation.revealSpeed
        startsAtTarget: true
    }

    component Foot: Column {
        id: foot

        spacing: Appearance.padding.large

        RailClock {
            anchors.horizontalCenter: parent.horizontalCenter
            size: Appearance.font.size.normal * 1.15
            wide: root.glance === "wide"
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: SettingsState.v("sbBatt") && SettingsState.hasBattery
            width: Math.round(root.rail * 0.3)
            height: 52
            pill: "object"
            color: Appearance.colour.fillStronger

            SquircleRect {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * 0.7
                pill: "object"
                color: Appearance.colour.text
            }
        }
    }

    RailStretch {
        width: root.width
        rail: root.rail
        first: true

        art: Item {
            Foot {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Appearance.padding.large
                visible: root.glance === "rail top"
            }
        }

        PageRows {
            width: parent.width
            refs: ["sidebar", "railWidth"]
            joinedBelow: screens.visible
        }

        ScreensRow {
            id: screens

            joinedAbove: true
        }
    }

    RailStretch {
        width: root.width
        rail: root.rail

        art: Item {
            RailTray {
                anchors.centerIn: parent
                room: parent.height
            }
        }

        PageRows {
            width: parent.width
            refs: ["tray", "trayMax", "iconMode"]
        }
    }

    RailStretch {
        width: root.width
        rail: root.rail

        art: Item {
            Column {
                id: pips

                readonly property int count: SettingsState.v("persistent")
                readonly property real each: Math.min(9, (parent.height - 14) / pips.count - pips.spacing)

                anchors.centerIn: parent
                spacing: 4

                Repeater {
                    model: pips.count

                    delegate: SquircleRect {
                        required property int index

                        width: Math.round(root.rail * 0.3)
                        height: index === 0 ? pips.each * 1.6 : pips.each
                        pill: "object"
                        color: index === 0 ? Appearance.colour.text : Appearance.colour.textFaint
                    }
                }
            }
        }

        WorkspacesRow {}
    }

    RailStretch {
        width: root.width
        rail: root.rail

        art: Column {
            topPadding: 18
            spacing: 56

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: ({
                        always: 0.45,
                        new: 1
                    })[SettingsState.v("sbUpdate")] ?? 0
                name: SettingsState.v("sbUpdate") === "always" ? "update" : "system_update_alt"
                fill: 1
                color: Appearance.colour.text
            }

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: SettingsState.v("sbSound") ? 1 : 0
                name: "mic"
                fill: 1
                color: Appearance.colour.alarm
            }
        }

        PageRows {
            width: parent.width
            refs: ["sbUpdate", "sbSound"]
        }
    }

    RailStretch {
        width: root.width
        rail: root.rail
        last: true

        art: Item {
            Foot {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - Appearance.padding.large
                visible: root.glance === "rail" || root.glance === "wide"
            }
        }

        GlanceRow {
            joinedBelow: true
        }

        PageRows {
            width: parent.width
            refs: ["sbClock", "sbClockSize", "sbDate", "sbBatt"]
            joinedAbove: true
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "More"
    }
}
