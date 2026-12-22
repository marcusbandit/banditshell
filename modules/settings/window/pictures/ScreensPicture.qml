pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.screens
import "../../screens.js" as Screens

Item {
    id: root

    required property ScreenMap map
    property string shown: ""

    readonly property var rects: SettingsState.screenRects
    readonly property bool night: SettingsState.v("nightSched") !== "off"
    readonly property real room: root.map.down - (root.night ? root.map.unit * 24 : 0)
    readonly property var view: Screens.fit(root.rects, root.map.across, root.room, root.map.gap * 3)

    Repeater {
        model: SettingsState.monitorNames

        delegate: Item {
            id: mon

            required property string modelData

            readonly property var r: root.rects.find(x => x.name === mon.modelData) ?? null
            readonly property bool picked: Monitors.selected === mon.modelData
            readonly property bool on: SettingsState.screenOn(mon.modelData)
            readonly property string follows: SettingsState.screenMirror(mon.modelData)
            readonly property string band: SettingsState.bandOf(mon.modelData)

            component Glide: Follow {
                speed: Appearance.animation.revealSpeed
                epsilon: 0.3
                startsAtTarget: true
            }

            Glide {
                id: gx

                target: root.view.ox + (mon.r?.x ?? 0) * root.view.k
            }

            Glide {
                id: gy

                target: root.view.oy + (mon.r?.y ?? 0) * root.view.k
            }

            Glide {
                id: gw

                target: (mon.r?.w ?? 0) * root.view.k
            }

            Glide {
                id: gh

                target: (mon.r?.h ?? 0) * root.view.k
            }

            x: gx.value + 2
            y: gy.value + 2
            width: Math.max(0, gw.value - 4)
            height: Math.max(0, gh.value - 4)
            visible: !!mon.r

            SquircleRect {
                anchors.fill: parent
                radius: 6
                color: SettingsLook.pane
            }

            SquircleImage {
                anchors.fill: parent
                visible: mon.on && SettingsState.v("wallOn")
                radius: 6
                source: Wallpaper.faceOf(Wallpaper.currentOn(mon.follows || mon.modelData))
                focusPoint: Wallpaper.focusOn(mon.follows || mon.modelData, Wallpaper.currentOn(mon.follows || mon.modelData))
                fillMode: Image.PreserveAspectCrop
            }

            SquircleRect {
                x: 3
                y: 3
                width: Math.max(6, parent.width * 0.035)
                height: parent.height - 6
                radius: 3
                visible: mon.on && SettingsState.v("sidebar") && SettingsState.barOn(mon.modelData)
                color: Appearance.colour.surfaceSolid
                stroke: SettingsLook.line
                strokeWidth: 1
            }

            SquircleRect {
                anchors.fill: parent
                radius: 6
                color: "transparent"
                stroke: mon.picked ? Appearance.colour.chosen : SettingsLook.line
                strokeWidth: mon.picked ? 3 : 2
            }

            Column {
                anchors.centerIn: parent
                spacing: 4

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !mon.on || !!mon.follows
                    name: mon.on ? "flip" : "power_settings_new"
                    size: Math.min(32, mon.height * 0.3)
                    color: Appearance.colour.text
                }

                Repeater {
                    model: !mon.on || !root.map.named || mon.height < 64 ? [] : [mon.modelData, mon.r?.pw && mon.width > 170 ? `${mon.r.pw} × ${mon.r.ph}` : "", mon.band && mon.height > 110 ? SettingsState.bandLabel(mon.band) : ""].filter(Boolean)

                    delegate: MapFact {
                        required property string modelData
                        required property int index

                        anchors.horizontalCenter: parent?.horizontalCenter
                        height: 28
                        icon: mon.width < 130 ? "" : index === 0 ? "desktop_windows" : index === 1 ? "aspect_ratio" : "grid_view"
                        text: modelData
                        color: SettingsLook.pane
                        visible: mon.height > 34 + index * 34
                        room: mon.width - 24
                    }
                }
            }

            MouseArea {
                Accessible.role: Accessible.RadioButton
                Accessible.name: mon.modelData
                Accessible.checked: mon.picked
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Monitors.selected = mon.modelData
            }
        }
    }

    NightBars {
        x: root.map.gap * 3
        y: root.map.down - height - root.map.gap * 1.5
        width: root.map.across - root.map.gap * 6
        height: root.map.unit * 16
        visible: root.night
    }

    ChangedFact {
        map: root.map
        above: true
        keys: ["scr:hz", "scr:vrr", "scr:scale", "warmest", "warmEase", "level", "warmth"]
    }
}
