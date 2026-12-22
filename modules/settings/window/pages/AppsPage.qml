pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import "apps"

Column {
    id: root

    property var place: null

    readonly property int across: root.width >= 560 ? 2 : 1
    readonly property real half: (root.width - SettingsLook.gap * (root.across - 1)) / root.across

    width: parent ? parent.width : 0

    PageGroup {
        width: root.width

        UpdateHero {}

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["updChannel"]
        }
    }

    PageGroup {
        width: root.width
        title: "Default apps"

        Grid {
            width: root.width
            columns: root.across
            spacing: SettingsLook.gap

            Repeater {
                id: picks

                model: ["defBrowser", "defFiles", "defTerm", "defMail", "defImages", "defVideo"]

                delegate: DefaultPick {
                    required property string modelData
                    required property int index

                    width: root.half
                    height: root.across > 1 ? Math.max(implicitHeight, picks.itemAt(index ^ 1)?.implicitHeight ?? 0) : implicitHeight
                    key: modelData
                }
            }
        }
    }

    PageGroup {
        width: root.width
        title: "Startup apps"

        PageRows {
            width: root.width
            refs: ["w:startup"]
        }
    }

    PageGroup {
        width: root.width
        title: "Clock and calendar"

        Grid {
            width: root.width
            columns: root.across
            spacing: SettingsLook.gap

            ClockCard {
                id: clock

                width: root.half
                height: root.across > 1 ? Math.max(clock.implicitHeight, week.implicitHeight) : clock.implicitHeight
            }

            WeekCard {
                id: week

                width: root.half
                height: root.across > 1 ? Math.max(clock.implicitHeight, week.implicitHeight) : week.implicitHeight
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Files"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Terminal in Files"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Screenshots"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Streaming"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Updates"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Time zone and language"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Desktop shell"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Backup and restore"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "About"
    }

    PageGroup {
        width: root.width
        title: "Recent changes"

        PageRows {
            width: root.width
            refs: ["w:recent"]
        }
    }
}
