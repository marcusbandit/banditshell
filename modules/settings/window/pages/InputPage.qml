import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import "input"

Column {
    id: root

    property var place: null

    readonly property bool pair: root.width >= 560
    readonly property bool pads: SettingsState.touchpads.length > 0

    width: parent ? parent.width : 0

    Shortcuts {
        width: root.width
    }

    PageGroup {
        width: root.width
        title: "Typing"

        PagePane {
            joinedBottom: true

            Layouts {}
        }

        PagePane {
            joinedTop: true

            Column {
                width: parent.width
                spacing: Appearance.padding.large

                RepeatField {
                    width: parent.width
                    delay: SettingsState.v("kbDelay")
                    rate: SettingsState.v("kbRate")
                }

                Grid {
                    id: rates

                    readonly property real share: root.pair ? (width - columnSpacing) / 2 : width

                    width: parent.width
                    columns: root.pair ? 2 : 1
                    columnSpacing: 32
                    rowSpacing: Appearance.padding.large

                    PageSlider {
                        width: rates.share
                        key: "kbDelay"
                        label: "Repeat delay"
                    }

                    PageSlider {
                        width: rates.share
                        key: "kbRate"
                        label: "Repeat speed"
                    }
                }
            }
        }
    }

    PageGroup {
        width: root.width
        title: root.pads ? "Mouse and touchpad" : "Mouse"

        Grid {
            id: hands

            readonly property bool split: root.pads && root.pair
            readonly property real share: hands.split ? (width - columnSpacing) / 2 : width

            width: root.width
            columns: hands.split ? 2 : 1
            columnSpacing: SettingsLook.gap
            rowSpacing: SettingsLook.gap

            PagePane {
                id: mouse

                width: hands.share
                height: hands.split ? Math.max(mouse.implicitHeight, pad.implicitHeight) : mouse.implicitHeight

                Pointing {
                    width: parent.width
                    beside: !root.pads && root.pair
                    speedKey: "mouseSpeed"
                    keys: ["mouseNatural"]
                    icon: "mouse"
                }
            }

            PagePane {
                id: pad

                width: hands.share
                height: hands.split ? Math.max(mouse.implicitHeight, pad.implicitHeight) : pad.implicitHeight
                visible: root.pads

                Pointing {
                    width: parent.width
                    speedKey: "padSpeed"
                    keys: ["naturalScroll", "tapClick"]
                    icon: "touchpad_mouse"
                }
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Shortcut sheet"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Touch screen"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Pen"
    }
}
