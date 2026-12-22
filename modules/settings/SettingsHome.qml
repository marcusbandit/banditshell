pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import "catalogue.js" as Catalogue
import "profile.js" as Profile

Column {
    id: root

    readonly property var s: SettingsState
    readonly property real tileGap: Appearance.stroke.line
    property int looseTile: -1
    readonly property int columns: SettingsView.tiny ? 2 : 3
    readonly property real tileWidth: Math.floor((root.width - root.tileGap * (root.columns - 1)) / root.columns)
    property real uptime: 0

    readonly property var tiles: [
        { page: "colour", icon: "palette", title: "Colour" },
        { page: "wallpaper", icon: "wallpaper", title: "Wallpaper" },
        { page: "widgets", icon: "widgets", title: "Widgets" },
        { page: "sidebar", icon: "side_navigation", title: "Sidebar" },
        { page: "notifications", icon: "notifications", title: "Notifications" },
        { page: "lock", icon: "lock", title: "Lock and idle" }
    ].filter(t => !!Catalogue.PAGE_BY_ID[t.page])

    spacing: Appearance.padding.large

    WallClock {
        id: clock

        precision: WallClock.Minutes
        enabled: root.visible
        onDateChanged: uptimeFile.reload()
    }

    FileView {
        id: uptimeFile

        path: "/proc/uptime"
        printErrors: false
        onLoaded: root.uptime = Number(text().split(" ")[0]) || 0
    }

    Column {
        width: parent.width
        topPadding: Appearance.padding.normal
        spacing: Appearance.padding.small

        SettingsAvatar {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 88
            height: 88
        }

        Item {
            width: 1
            height: Appearance.padding.small
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: `${Profile.greeting(clock.hours)}, ${Quickshell.env("USER") || "you"}`
            font.pixelSize: Appearance.font.size.display
            font.weight: Font.DemiBold
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: `${TimeFormat.dateText(clock.date, "headline") ?? ""} · ${TimeFormat.time(clock.date, false)}`
            color: Appearance.colour.textFaint
        }

        Item {
            width: 1
            height: Appearance.padding.small
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Appearance.padding.small

            Chip {
                icon: "schedule"
                text: Profile.uptimeText(root.uptime)
                visible: root.uptime > 0
            }

            Chip {
                glyph: Profile.distroGlyph(SettingsState.os)
                text: SettingsState.os
            }
        }
    }

    StyledText {
        x: Appearance.padding.small
        text: "Make it yours"
        font.pixelSize: Appearance.font.size.small
        font.weight: Font.Bold
        font.letterSpacing: 0.5
        color: Appearance.colour.textDim
    }

    Flow {
        width: parent.width
        spacing: root.tileGap

        Repeater {
            model: root.tiles

            delegate: Item {
                id: tile

                Accessible.role: Accessible.Button
                Accessible.name: tile.modelData.title
                Accessible.description: tile.status
                Accessible.onPressAction: SettingsView.go(tile.modelData.page)

                readonly property string status: String(Catalogue.PAGE_BY_ID[tile.modelData.page]?.status?.(root.s) ?? "")

                required property var modelData
                required property int index

                readonly property int count: root.tiles.length
                readonly property int column: tile.index % root.columns
                readonly property bool hasLeft: tile.column > 0
                readonly property bool hasRight: tile.column < root.columns - 1 && tile.index + 1 < tile.count
                readonly property bool hasAbove: tile.index >= root.columns
                readonly property bool hasBelow: tile.index + root.columns < tile.count
                readonly property bool loose: tileHover.hovered || tilePress.pressed

                onLooseChanged: if (tile.loose)
                    root.looseTile = tile.index;
                else if (root.looseTile === tile.index)
                    root.looseTile = -1

                width: root.tileWidth
                height: 88

                SettingsTile {
                    id: face

                    anchors.fill: parent
                    anchors.margins: squeeze.value
                    color: tile.loose ? Appearance.colour.fillStronger : Appearance.colour.tile
                    joinedLeft: tile.hasLeft
                    joinedRight: tile.hasRight
                    joinedTop: tile.hasAbove
                    joinedBottom: tile.hasBelow
                    loose: tile.loose
                    looseLeft: tile.hasLeft && root.looseTile === tile.index - 1
                    looseRight: tile.hasRight && root.looseTile === tile.index + 1
                    looseAbove: tile.hasAbove && root.looseTile === tile.index - root.columns
                    looseBelow: tile.hasBelow && root.looseTile === tile.index + root.columns

                    Spring {
                        id: squeeze

                        target: tilePress.pressed ? Appearance.padding.hair : 0
                        stiffness: 420
                        damping: 26
                        epsilon: 0.01
                    }
                }

                Item {
                    id: mark

                    x: Appearance.padding.card
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small + (parent.width / 2 - Appearance.rounding.small) * round.value
                        cornerPower: 2 + (Appearance.rounding.power - 2) * (1 - round.value)
                        color: tile.loose ? Appearance.colour.chosen : Appearance.colour.fillStrong

                        Spring {
                            id: round

                            target: tile.loose ? 0 : 1
                            stiffness: 260
                            damping: 18
                            epsilon: 0.002
                            Component.onCompleted: snap()
                        }
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: tile.modelData.icon
                        fill: tile.loose ? 1 : 0
                        color: tile.loose ? Appearance.colour.onChosen : Appearance.colour.text
                    }
                }

                Column {
                    x: mark.x + mark.width + Appearance.padding.normal
                    width: parent.width - x - Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        text: tile.modelData.title
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        visible: text !== ""
                        text: tile.status
                        color: Appearance.colour.textFaint
                        elide: Text.ElideRight
                    }
                }

                HoverHandler {
                    id: tileHover
                }

                MouseArea {
                    id: tilePress

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsView.go(tile.modelData.page)
                }
            }
        }
    }

    component Chip: Item {
        id: chip

        property string icon: ""
        property string glyph: ""
        property string text: ""

        implicitWidth: chipRow.implicitWidth + Appearance.padding.normal * 2
        implicitHeight: 30

        SquircleRect {
            anchors.fill: parent
            pill: "object"
            color: Appearance.colour.fill
            stroke: Appearance.colour.separator
            strokeWidth: 1
        }

        Row {
            id: chipRow

            anchors.centerIn: parent
            spacing: Appearance.padding.small

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.icon !== ""
                name: chip.icon
                size: Math.round(Appearance.font.iconSize * 0.9)
                color: Appearance.colour.textDim
            }

            StyledText {
                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.glyph !== ""
                text: chip.glyph
                font.family: Appearance.font.brand
                color: Appearance.colour.textDim
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.text
                color: Appearance.colour.textDim
            }
        }
    }
}
