import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "power"
import "../../places.js" as Places

Column {
    id: root

    property var place: null

    readonly property bool pair: root.width >= 560
    readonly property bool modes: SettingsState.profileChoices.length > 0

    width: parent ? parent.width : 0

    PageGroup {
        width: root.width
        visible: SettingsState.hasBattery

        PagePane {
            joinedBottom: true

            BatteryGauge {}
        }

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["chargeLimit", "lowAction"]
        }
    }

    PageGroup {
        width: root.width
        title: "Power mode"

        ModeTiles {
            visible: root.modes
        }

        PageRows {
            width: root.width
            visible: !root.modes
            refs: ["profile"]
        }
    }

    PageGroup {
        width: root.width
        title: "When you are away"

        PageRows {
            width: root.width
            refs: ["idleNote"]
        }

        PagePane {
            AwayLine {}
        }
    }

    PageGroup {
        width: root.width
        title: "Lock screen"

        PagePane {
            id: lock

            Item {
                id: inside

                readonly property real half: root.pair ? (width - 28) / 2 : width

                width: parent.width
                height: root.pair ? controls.height : sample.height + 20 + controls.height

                LockSample {
                    id: sample

                    width: inside.half
                    height: root.pair ? controls.height : width * 0.56

                    SettingsButton {
                        readonly property var row: Places.rowFor("act:lockNow")

                        x: (parent.width - width) / 2
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 14
                        text: "Lock now"
                        icon: "lock"
                        onClicked: SettingsActions.run("lockNow")
                    }
                }

                Column {
                    id: controls

                    x: root.pair ? inside.half + 28 : 0
                    y: root.pair ? 0 : sample.height + 20
                    width: inside.half
                    spacing: 14

                    PageSlider {
                        key: "lockBlur"
                    }

                    PageSlider {
                        key: "lockDim"
                    }

                    PageSlider {
                        key: "lockDesat"
                    }

                    PageSegments {
                        key: "lockClock"
                        label: "Clock"
                        said: ""
                    }
                }
            }
        }
    }

    PageGroup {
        width: root.width
        visible: SettingsState.hasLid
        title: "Closing the lid"

        Grid {
            id: lids

            readonly property int across: root.pair ? 3 : 1

            width: root.width
            columns: lids.across
            spacing: SettingsLook.gap

            LidCard {
                width: (lids.width - lids.spacing * (lids.across - 1)) / lids.across
                key: "lidBattery"
                icon: "battery_5_bar"
            }

            LidCard {
                width: (lids.width - lids.spacing * (lids.across - 1)) / lids.across
                key: "lidPlugged"
                icon: "power"
            }

            LidCard {
                width: (lids.width - lids.spacing * (lids.across - 1)) / lids.across
                key: "lidDocked"
                named: "Docked"
                icon: "monitor"
            }
        }
    }

    PageGroup {
        width: root.width
        title: "Screen time"

        PagePane {
            joinedBottom: true

            Column {
                width: parent.width
                spacing: 24

                DayUse {}

                PageSlider {
                    key: "capHours"
                }
            }
        }

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["greyCap", "breaks"]
        }
    }
}
