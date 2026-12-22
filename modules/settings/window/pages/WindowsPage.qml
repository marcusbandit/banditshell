pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.scenes
import qs.modules.settings.window
import "windows"

Column {
    id: root

    required property var place

    readonly property bool wide: root.width >= 560

    PageGroup {
        width: root.width

        Grid {
            width: parent.width
            columns: root.wide ? 2 : 1
            spacing: root.wide ? SettingsLook.gap : 2

            PagePane {
                width: root.wide ? Math.round(root.width * 0.42) : root.width
                height: root.wide ? shape.height : 220
                pad: 6
                joinedBottom: !root.wide

                CornerStudy {
                    anchors.fill: parent
                }
            }

            PageRows {
                id: shape

                width: root.wide ? root.width - Math.round(root.width * 0.42) - SettingsLook.gap : root.width
                joinedAbove: !root.wide
                refs: ["rounding", "power", "border"]
            }
        }
    }

    PageGroup {
        width: root.width
        topPadding: SettingsLook.gap

        PageRows {
            width: parent.width
            refs: ["gapsIn", "borderSize", "pushBorders", "follow"]
        }
    }

    PageGroup {
        width: root.width
        title: "Layout"
        resets: ["layout"]

        PageRows {
            width: parent.width
            refs: ["w:winLayouts"]
        }
    }

    PageGroup {
        width: root.width
        title: "Motion"

        Grid {
            width: parent.width
            columns: root.wide ? 2 : 1
            spacing: SettingsLook.gap

            Repeater {
                model: [["anim", "pace"], ["workspaceSlide", "slide"]]

                delegate: Column {
                    id: sample

                    required property var modelData

                    width: root.wide ? (root.width - SettingsLook.gap) / 2 : root.width
                    spacing: 2

                    PagePane {
                        id: stage

                        width: sample.width
                        height: Math.round((sample.width - pad * 2) * 9 / 16) + pad * 2
                        pad: 6
                        joinedBottom: true

                        HoverHandler {
                            id: over
                        }

                        MiniDesk {
                            anchors.fill: parent
                            scene: sample.modelData[1]
                            passes: 3
                            options: ({
                                    slide: SettingsState.v("workspaceSlide"),
                                    tried: `${SettingsState.v(sample.modelData[0])} ${over.hovered}`
                                })
                        }
                    }

                    PageRows {
                        width: sample.width
                        joinedAbove: true
                        refs: [sample.modelData[0]]
                    }
                }
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Moving windows"

        content: Column {
            spacing: 2

            PageRows {
                width: parent.width
                refs: ["edgeLift"]
                joinedBelow: true
            }

            DropCards {
                width: parent.width
            }

            PageRows {
                width: parent.width
                refs: ["followSent"]
                joinedAbove: true
            }
        }
    }

    PageFold {
        width: root.width
        home: root.place
        named: "Screen edges"
    }
}
