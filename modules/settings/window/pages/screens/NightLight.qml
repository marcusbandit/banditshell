pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.sound
import "evening.js" as Evening
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property string mode: SettingsState.v("nightSched")
    readonly property bool lost: root.mode !== "off" && !Display.warmWindow
    readonly property var altered: ["nightSched", "warmFrom", "warmTo"].filter(k => SettingsState.offersReset(k))
    readonly property var modes: Catalogue.options(Catalogue.ROW_BY_KEY.nightSched, SettingsState)

    MuteButton {
        id: lamp

        icon: "nightlight"
        label: "Night light now"
        on: Display.warm
        onClicked: SettingsState.set("warm", !Display.warm)
    }

    StyledText {
        id: name

        x: lamp.width + 20
        y: 2
        text: "Night light"
        font.weight: Font.DemiBold
    }

    SettingsTool {
        x: name.x + name.implicitWidth + 4
        y: name.y + (name.height - height) / 2
        size: 30
        visible: root.altered.length > 0
        icon: "restart_alt"
        tip: "reset the schedule"
        onClicked: root.altered.forEach(k => SettingsState.reset(k))
    }

    StyledText {
        anchors.right: parent.right
        y: 2
        text: Display.warm ? Catalogue.format(Catalogue.ROW_BY_KEY.warmth, SettingsState.v("warmth"), SettingsState) : "Off now"
        color: Appearance.colour.textDim
    }

    SettingsTrack {
        id: warmth

        property var row: Places.rowFor("warmth")

        Accessible.name: "Night light warmth"
        x: name.x
        y: 2 + Appearance.font.line.small + 2
        width: parent.width - x
        value: SettingsState.v("warmth")
        to: 100
        step: 1
        wheelStep: 5
        hue: Display.warm ? bars.warm : Appearance.colour.textFaint
        onMoved: v => SettingsState.set("warmth", v)
    }

    PageSetting {
        Accessible.ignored: true
        anchors.fill: warmth
        headed: false
        row: warmth.row
        z: -1
    }

    PageSetting {
        Accessible.ignored: true
        anchors.fill: picks
        headed: false
        row: picks.row
        z: -1
    }

    Item {
        id: night

        y: 80
        width: parent.width
        height: 148

        NightBars {
            id: bars

            y: 36
            width: parent.width
            height: 84
        }

        Repeater {
            model: [[720, 0], [1080, 0.25], [0, 0.5], [360, 0.75]]

            delegate: StyledText {
                required property var modelData

                Accessible.ignored: true
                x: modelData[1] * night.width
                y: 126
                text: SettingsState.minuteText(modelData[0])
                color: Appearance.colour.textFaint
            }
        }

        Rectangle {
            readonly property real at: Evening.placeOf(clock.now) * night.width

            x: Math.round(at)
            y: 30
            width: 2
            height: 90
            color: Appearance.colour.text

            SquircleRect {
                x: -3
                y: -4
                width: 8
                height: 8
                pill: "object"
                color: Appearance.colour.text
            }
        }

        Timer {
            id: clock

            property int now: bars.minuteOf(Date.now())

            interval: 30000
            repeat: true
            running: root.visible
            onTriggered: clock.now = bars.minuteOf(Date.now())
        }

        NightHandle {
            setting: "warmFrom"
            label: "Warm from"
            room: night.width
            shown: root.mode === "set times" || bars.timed
            still: root.mode !== "set times"
            minutes: bars.from
        }

        NightHandle {
            setting: "warmTo"
            label: "Warm until"
            closing: true
            room: night.width
            shown: root.mode === "set times" || bars.timed
            still: root.mode !== "set times"
            minutes: bars.to
        }
    }

    SettingsSegments {
        id: picks

        property var row: Places.rowFor("nightSched")

        Accessible.name: "Night light schedule"
        y: night.y + night.height + Appearance.padding.card
        width: parent.width
        options: root.modes.map(o => Catalogue.sentence(String(o[1])))
        current: root.modes.findIndex(o => o[0] === root.mode)
        onPicked: i => SettingsState.set("nightSched", root.modes[i][0])
    }

    Row {
        y: picks.y + picks.height + (visible ? Appearance.padding.card : 0)
        height: visible ? implicitHeight : 0
        visible: root.lost
        spacing: Appearance.padding.normal

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Catalogue.sentence(SettingsState.scheduleDetail)
            color: Appearance.colour.alarm
        }

        SettingsButton {
            visible: root.mode === "sunset"
            text: "Set time zone"
            onClicked: SettingsView.openRow(Catalogue.ROW_BY_KEY.zone)
        }
    }
}
