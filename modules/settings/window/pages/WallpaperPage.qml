import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import "wallpaper"

Column {
    id: root

    required property var place

    PageGroup {
        width: root.width
        spacing: SettingsLook.gap

        ScreenTarget {
            width: parent.width
        }

        Item {
            width: 1
            height: 6
            visible: SettingsState.screenCount > 1
        }

        PageRows {
            width: parent.width
            spacing: SettingsLook.gap
            refs: ["w:walls", "w:wallPlace"]
        }
    }

    PageGroup {
        width: root.width
        title: "When it changes"
        resets: ["wallTransition"]

        ChangeCards {}

        PageRows {
            width: parent.width
            joinedAbove: true
            refs: ["wallReveal", "act:installCutout"]
        }
    }

    PageGroup {
        width: root.width
        title: "Animated wallpapers"

        PageRows {
            width: parent.width
            refs: ["wallAnim", "wallAudio"]
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Picture"
    }
}
