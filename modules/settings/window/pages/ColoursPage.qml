import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import "colours"

Column {
    id: root

    required property var place

    PageGroup {
        width: root.width
        spacing: SettingsLook.gap

        ModeCards {
            width: parent.width
        }

        PageRows {
            width: parent.width
            refs: ["oled"]
        }
    }

    PageGroup {
        width: root.width
        title: "Theme"

        PageRows {
            width: parent.width
            spacing: SettingsLook.gap
            refs: ["w:themes", "w:themeEditor"]
        }
    }

    PageGroup {
        width: root.width
        title: "Panels"

        ShadeStrip {
            width: parent.width
        }

        PageRows {
            width: parent.width
            joinedAbove: true
            refs: ["surfaceAlpha"]
        }
    }

    PageGroup {
        width: root.width
        title: "Icon colours"
        resets: ["hues"]

        HueCards {
            width: parent.width
        }
    }

    PageGroup {
        width: root.width
        title: "Text size"
        resets: ["fontBase", "largerText"]

        TextCards {
            width: parent.width
        }
    }

    PageGroup {
        width: root.width
        title: "Font"
        resets: ["font"]

        FontCards {
            width: parent.width
        }
    }

    PageGroup {
        width: root.width
        title: "Icons"
        resets: ["iconFont"]

        IconCards {
            width: parent.width
        }

        Item {
            width: 1
            height: SettingsLook.gap - 4
        }

        PageRows {
            width: parent.width
            refs: ["iconScale"]
        }
    }

    PageGroup {
        width: root.width
        title: "Highlight"
        resets: ["accent"]

        AccentCards {
            width: parent.width
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Day and night themes"

        content: Column {
            spacing: SettingsLook.gap

            DayNight {
                width: parent.width
            }

            PageRows {
                width: parent.width
                refs: ["fromWall"]
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Accessibility"
    }
}
