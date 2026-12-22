pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../pages/apps"

Item {
    id: root

    required property ScreenMap map
    required property string shown

    readonly property real unit: root.map.unit
    readonly property real side: root.map.across * 0.06
    readonly property real gap: root.map.gap
    readonly property color ink: Appearance.colour.text
    readonly property color faint: Appearance.colour.fillStronger
    readonly property real tall: root.height - root.unit * 14
    readonly property var now: new Date(SettingsState.tick)

    readonly property var scenes: ({
            files: "files",
            terminal: "files",
            capture: "capture"
        })
    readonly property string scene: {
        const asked = root.map.recent ? root.map.openRows.find(r => r.k === root.map.recent) : null;
        if (root.map.recent)
            return root.scenes[asked?.page] ?? "home";
        const pages = root.map.openRows.map(r => r.page);
        return root.scenes[pages.find(p => root.scenes[p])] ?? "home";
    }

    component Even: Follow {
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    component Panel: SquircleRect {
        radius: Math.max(8, root.unit * 3)
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 1
    }

    component Scene: Item {
        id: stage

        property bool on: false

        anchors.fill: parent
        visible: seen.value > 0
        opacity: seen.value

        Follow {
            id: seen

            target: stage.on ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    Scene {
        on: root.scene === "home"

        Panel {
            id: shelf

            x: root.side
            y: root.unit * 7
            width: (root.width - root.side * 2 - root.gap) * 0.58
            height: root.tall

            readonly property real cell: (width - root.unit * 6) / 3
            readonly property real row: (height - dock.height - root.unit * 10) / 2

            Repeater {
                model: ["defBrowser", "defFiles", "defTerm", "defMail", "defImages", "defVideo"]

                delegate: Item {
                    id: app

                    required property string modelData
                    required property int index

                    x: root.unit * 3 + (app.index % 3) * shelf.cell
                    y: root.unit * 4 + Math.floor(app.index / 3) * shelf.row
                    width: shelf.cell
                    height: shelf.row

                    readonly property real mark: Math.min(app.width * 0.6, app.height * 0.66)

                    AppMark {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spec: SettingsState.v(app.modelData) ? DesktopIndex.markFor(SettingsState.v(app.modelData)) : ""
                        size: app.mark
                        color: root.ink
                    }

                    MapText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: app.mark + root.unit
                        room: app.width * 0.94
                        tall: app.height * 0.22
                        text: SettingsState.defaultName(app.modelData)
                        ink: root.map.recent === app.modelData ? root.ink : Appearance.colour.textDim
                    }
                }
            }

            SquircleRect {
                x: root.unit * 4
                y: dock.y - root.unit * 3
                width: parent.width - x * 2
                height: 1
                radius: 0
                color: SettingsLook.line
            }

            Row {
                id: dock

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - root.unit * 3.5
                height: root.unit * 11
                spacing: root.unit * 3

                Repeater {
                    model: SettingsState.v("startup").slice(0, Math.max(1, Math.floor((shelf.width - root.unit * 8) / (root.unit * 14))))

                    delegate: AppMark {
                        required property var modelData

                        spec: modelData.mark
                        size: root.unit * 11
                        color: root.ink
                        opacity: modelData.on ? 1 : 0.28
                    }
                }
            }
        }

        Panel {
            id: calendar

            x: shelf.x + shelf.width + root.gap
            y: shelf.y
            width: root.width - root.side - x
            height: root.tall * 0.66

            MapText {
                id: time

                x: root.unit * 4
                y: root.unit * 3
                room: parent.width - x * 2
                tall: parent.height * 0.26
                big: true
                text: TimeFormat.time(root.now, false)
                ink: root.ink
            }

            MapText {
                id: date

                x: root.unit * 4
                y: time.y + time.implicitHeight + root.unit * 0.6
                room: parent.width - x * 2
                tall: parent.height * 0.14
                text: TimeFormat.dateText(root.now, "headline")
                ink: Appearance.colour.textDim
            }

            WeekGrid {
                x: root.unit * 3
                y: date.y + date.implicitHeight + root.unit * 2
                width: parent.width - x * 2
                height: parent.height - y - root.unit * 3
                weeks: 3
            }
        }

        Panel {
            x: calendar.x
            y: calendar.y + calendar.height + root.gap
            width: calendar.width
            height: shelf.y + shelf.height - y

            Icon {
                id: state

                x: root.unit * 4
                anchors.verticalCenter: parent.verticalCenter
                name: Update.busy ? "cloud_download" : SettingsState.updateReady ? "system_update_alt" : Update.state === Update.failed ? "sync_problem" : "check_circle"
                fill: 1
                size: Math.min(parent.height * 0.5, root.unit * 12)
                color: Update.state === Update.failed ? Appearance.colour.updateFailed : root.ink
            }

            Column {
                x: state.x + state.width + root.unit * 3
                anchors.verticalCenter: parent.verticalCenter

                MapText {
                    room: calendar.width - parent.x - root.unit * 3
                    tall: root.unit * 8
                    text: SettingsState.updateReady ? Update.targetVersion || `${Update.behind} new` : SettingsState.version
                    ink: root.ink
                }

                MapText {
                    room: calendar.width - parent.x - root.unit * 3
                    tall: root.unit * 7
                    text: Update.branch === "stable" ? "Stable" : Update.branch === "main" ? "Newest" : Update.branch
                    ink: Appearance.colour.textDim
                }
            }
        }
    }

    Scene {
        on: root.scene === "files"

        FilesSample {
            x: root.side
            y: root.unit * 7
            width: root.width - root.side * 2
            height: root.tall
            unit: root.unit
        }
    }

    Scene {
        on: root.scene === "capture"

        id: capture

        readonly property bool streaming: root.map.recent.startsWith("stream") || !root.map.openRows.some(r => r.k === "outline")

        Item {
            id: shot

            anchors.fill: parent
            visible: !capture.streaming

            readonly property rect cut: Qt.rect(width * 0.22, height * 0.16, width * 0.56, height * 0.58)
            readonly property var shades: [[0, 0, width, cut.y], [0, cut.y, cut.x, cut.height], [cut.x + cut.width, cut.y, width - cut.x - cut.width, cut.height], [0, cut.y + cut.height, width, height - cut.y - cut.height]]

            Repeater {
                model: shot.shades

                delegate: Rectangle {
                    required property var modelData

                    x: modelData[0]
                    y: modelData[1]
                    width: modelData[2]
                    height: modelData[3]
                    color: Appearance.colour.scrim
                }
            }

            SquircleRect {
                x: shot.cut.x - thick.value
                y: shot.cut.y - thick.value
                width: shot.cut.width + thick.value * 2
                height: shot.cut.height + thick.value * 2
                radius: 0
                stroke: Appearance.colour.chosen
                strokeWidth: thick.value
                visible: thick.value > 0

                Even {
                    id: thick

                    target: Number(SettingsState.v("outline"))
                }
            }

            Icon {
                x: shot.cut.x + shot.cut.width - width * 0.35
                y: shot.cut.y + shot.cut.height - height * 0.3
                name: "arrow_selector_tool"
                fill: 1
                size: Math.max(18, root.unit * 10)
                color: root.ink
            }
        }

        SquircleRect {
            visible: capture.streaming
            width: parent.width
            height: parent.height * band.value / 1440
            radius: 0
            color: SettingsLook.pane

            Even {
                id: band

                target: SettingsState.v("stream") ? Number(SettingsState.v("streamHeight")) : 0
            }
        }

        Icon {
            visible: capture.streaming
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.unit * 12
            name: "cast"
            fill: SettingsState.v("stream") ? 1 : 0
            size: Math.max(28, root.unit * 24)
            color: SettingsState.v("stream") ? root.ink : Appearance.colour.textFaint
        }
    }

    RecentFact {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - height - root.unit * 2
        map: root.map
        drawn: ["defBrowser", "defFiles", "defTerm", "defMail", "defImages", "defVideo", "startup", "clock24", "dateFormat", "firstDay", "weekNumbers", "updChannel", "filesView", "filesHidden", "filesZoom", "termRows", "termColours", "outline", "stream", "streamHeight"]
    }
}
