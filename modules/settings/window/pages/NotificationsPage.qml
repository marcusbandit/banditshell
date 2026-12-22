pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.widgets
import qs.modules.settings.window
import "notifications"
import "../../places.js" as Places

Column {
    id: root

    required property var place

    readonly property bool narrow: root.width < 520
    readonly property real half: root.narrow ? root.width : (root.width - 2) / 2

    PageGroup {
        width: root.width

        PagePane {
            joinedBottom: true

            PageSetting {
                id: placeSetting

                row: Places.rowFor("notifPlace")
                headed: false

                Row {
                    width: parent.width
                    spacing: Appearance.padding.normal

                    Repeater {
                        model: [["corner", "Screen corner"], ["island", "Top island"]]

                        delegate: PageChoice {
                            id: spot

                            required property var modelData

                            width: (parent.width - Appearance.padding.normal) / 2
                            label: spot.modelData[1]
                            on: placeSetting.value === spot.modelData[0]
                            onPicked: placeSetting.set(spot.modelData[0])

                            PlaceFace {
                                anchors.fill: parent
                                island: spot.modelData[0] === "island"
                                ink: spot.ink
                            }
                        }
                    }
                }
            }
        }

        Grid {
            columns: root.narrow ? 1 : 2
            spacing: 2

            PagePane {
                width: root.half
                joinedTop: true
                joinedRight: !root.narrow
                joinedBottom: root.narrow

                PageSetting {
                    id: stay

                    row: Places.rowFor("notifTimeout")
                    reading: `${stay.value} s`
                    trailing: SettingsTool {
                        icon: "send"
                        tip: "send a test"
                        onClicked: SettingsActions.run("testNotif", stay.row, stay)
                    }

                    Column {
                        width: parent.width
                        spacing: Appearance.padding.normal

                        PopupSample {
                            width: parent.width
                            seconds: stay.value
                        }

                        SettingsTrack {
                            Accessible.name: stay.label
                            width: parent.width
                            from: stay.row.min
                            to: stay.row.max
                            value: stay.value
                            onMoved: v => stay.set(v)
                        }
                    }
                }
            }

            PagePane {
                width: root.half
                joinedTop: true
                joinedLeft: !root.narrow

                PageSetting {
                    id: most

                    row: Places.rowFor("notifPopups")
                    reading: `${most.value}`

                    Column {
                        width: parent.width
                        spacing: Appearance.padding.normal

                        PopupStack {
                            width: parent.width
                            count: most.value
                            most: most.row.max
                            onPicked: n => most.set(n)
                        }

                        SettingsTrack {
                            Accessible.name: most.label
                            width: parent.width
                            from: most.row.min
                            to: most.row.max
                            value: most.value
                            onMoved: v => most.set(v)
                        }
                    }
                }
            }
        }
    }

    PageGroup {
        width: root.width
        title: "Quiet"

        PageRows {
            width: parent.width
            refs: ["dnd"]
            joinedBelow: true
        }

        PagePane {
            joinedTop: true

            PageSetting {
                id: nightly

                row: Places.rowFor("dndNightly")
                reading: nightly.value ? `${SettingsState.minuteText(SettingsState.v("nightFrom"))} to ${SettingsState.minuteText(SettingsState.v("nightTo"))}` : ""
                trailing: Toggle {
                    Accessible.name: nightly.label
                    anchors.verticalCenter: parent.verticalCenter
                    zoom: 1.15
                    ink: SettingsLook.inkOn(SettingsLook.hue)
                    checked: !!nightly.value
                    onToggled: nightly.set(!nightly.value)
                }

                NightBand {
                    width: parent.width
                }
            }
        }
    }

    PageGroup {
        width: root.width
        title: "Modes"

        ModesWidget {
            width: parent.width
            row: Places.rowFor("w:modes")
        }
    }

    PageGroup {
        width: root.width
        title: "Apps"

        RulesWidget {
            width: parent.width
            row: Places.rowFor("w:rules")
            joinedBelow: true
        }

        PageRows {
            width: parent.width
            refs: ["notifHistory"]
            joinedAbove: true
        }
    }

    PageGroup {
        width: root.width
        title: "Sounds"

        PageRows {
            width: parent.width
            refs: ["alerts"]
            joinedBelow: true
        }

        PagePane {
            joinedTop: true

            Column {
                width: parent.width
                spacing: Appearance.padding.normal

                PageSetting {
                    id: sound

                    row: Places.rowFor("alertSet")
                    headed: false

                    Row {
                        width: parent.width
                        spacing: Appearance.padding.normal

                        Repeater {
                            model: [["soft", "Soft"], ["clear", "Clear"], ["wood", "Wood"]]

                            delegate: PageChoice {
                                id: chime

                                required property var modelData

                                width: (parent.width - Appearance.padding.normal * 2) / 3
                                faceHeight: 56
                                label: chime.modelData[1]
                                on: sound.value === chime.modelData[0]
                                onPicked: sound.set(chime.modelData[0])

                                SoundWave {
                                    anchors.fill: parent
                                    sound: chime.modelData[0]
                                    ink: chime.ink
                                    loud: volume.value
                                }
                            }
                        }
                    }
                }

                PageSetting {
                    id: volume

                    row: Places.rowFor("alertVol")
                    reading: `${Math.round(volume.value * 100)}%`

                    SettingsTrack {
                        Accessible.name: volume.label
                        width: parent.width
                        step: volume.row.step
                        value: volume.value
                        onMoved: v => volume.set(v)
                    }
                }
            }
        }
    }

    PageGroup {
        width: root.width
        title: "Top island"

        Grid {
            id: notices

            readonly property int across: root.width < 420 ? 1 : root.width < 700 ? 2 : 4

            width: parent.width
            columns: notices.across
            spacing: SettingsLook.gap

            Repeater {
                model: ["islandMusic", "islandDownloads", "islandLevels", "islandShots", "islandCopied", "islandPrivacy", "islandBluetooth", "islandWifi"]

                delegate: NoticeTile {
                    required property string modelData

                    width: (notices.width - (notices.across - 1) * SettingsLook.gap) / notices.across
                    row: Places.rowFor(modelData)
                }
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Island size and time"
    }
}
