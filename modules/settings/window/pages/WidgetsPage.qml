pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.widgets
import qs.modules.settings.window
import "widgets"
import "../../places.js" as Places

Column {
    id: root

    required property var place

    PageGroup {
        width: root.width

        WidgetPickerWidget {
            width: parent.width
            row: Places.rowFor("w:widgetPicker")
        }
    }

    PageGroup {
        width: root.width
        topPadding: Appearance.padding.large

        PageRows {
            width: parent.width
            refs: ["widgetsOn"]
            joinedBelow: true
        }

        PagePane {
            joinedTop: true

            PageSetting {
                id: when

                row: Places.rowFor("widgetsShown")
                headed: false

                Row {
                    width: parent.width
                    spacing: Appearance.padding.normal

                    Repeater {
                        model: [["always", "Always"], ["empty", "Empty desktop only"]]

                        delegate: PageChoice {
                            id: choice

                            required property var modelData

                            width: (parent.width - Appearance.padding.normal) / 2
                            label: choice.modelData[1]
                            on: when.value === choice.modelData[0]
                            onPicked: when.set(choice.modelData[0])

                            ShownFace {
                                anchors.fill: parent
                                windows: choice.modelData[0] === "always"
                                ink: choice.ink
                            }
                        }
                    }
                }
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Alarms and timers"
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Editing with AI"
    }
}
