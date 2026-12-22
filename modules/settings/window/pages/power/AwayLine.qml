pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue
import "../../../durations.js" as Durations
import "away.js" as Away

Item {
    id: root

    readonly property bool narrow: root.width < 560
    readonly property real label: root.narrow ? 0 : 232
    readonly property real thumb: 24
    readonly property real track: root.width - root.label
    readonly property bool held: SettingsState.idleHandled

    readonly property var keys: ({
            lock: "idleLock",
            screensOff: "idleOff",
            sleep: "idleSuspend"
        })

    readonly property var stages: [
        {
            name: "lock",
            key: "idleLock",
            icon: "lock",
            label: "Lock"
        },
        {
            name: "screensOff",
            key: "idleOff",
            icon: "desktop_access_disabled",
            label: "Screens off"
        },
        {
            name: "sleep",
            key: "idleSuspend",
            icon: "bedtime",
            label: SettingsState.hasBattery && !root.held ? "Sleep on battery" : "Sleep"
        }
    ].filter(s => Catalogue.present(Catalogue.ROW_BY_KEY[s.key], SettingsState))

    readonly property var times: {
        const out = {};
        for (const stage of root.stages)
            out[stage.name] = Durations.minutesFromChoice(root.held ? SettingsState.idleTime(stage.name) : SettingsState.v(stage.key));
        return out;
    }

    readonly property var marks: root.narrow ? [1, 5, 15, 60, 0] : [1, 5, 15, 30, 60, 0]

    function placeOf(minutes: real): real {
        return root.label + root.thumb / 2 + Away.shareOf(minutes) * (root.track - root.thumb);
    }

    function put(from: var, name: string, minutes: int): void {
        const next = Away.settled(from, name, minutes);
        for (const stage of root.stages)
            if (next[stage.name] !== root.times[stage.name])
                SettingsState.set(stage.key, Durations.choiceFromMinutes(next[stage.name]));
    }

    width: parent ? parent.width : 0
    height: 34 + lanes.height

    Repeater {
        model: root.marks

        delegate: Item {
            id: mark

            required property int modelData

            x: root.placeOf(mark.modelData)

            StyledText {
                x: Math.max(-mark.x, Math.min(root.width - mark.x - width, -width / 2))
                text: mark.modelData === 0 ? "Never" : mark.modelData === 1 || mark.modelData >= 60 ? Durations.choiceFromMinutes(mark.modelData) : `${mark.modelData}`
                color: Appearance.colour.textFaint
            }

            SquircleRect {
                y: 30
                visible: !root.narrow
                width: 1
                height: root.height - y
                radius: 0
                color: Appearance.colour.separator
            }
        }
    }

    Column {
        id: lanes

        y: 34
        width: root.width

        Repeater {
            model: root.stages

            delegate: PageControl {
                id: lane

                required property var modelData

                readonly property int minutes: root.times[lane.modelData.name]
                readonly property string text: lane.held ?? Durations.choiceFromMinutes(lane.minutes)

                key: lane.modelData.key
                headed: false

                Item {
                    width: parent.width
                    height: root.narrow ? 76 : 56

                    HoverHandler {
                        id: over
                    }

                    Icon {
                        id: sign

                        y: root.narrow ? 6 : (parent.height - height) / 2
                        name: lane.modelData.icon
                        fill: 1
                        color: lane.minutes > 0 ? Appearance.colour.text : Appearance.colour.textFaint
                        opacity: undo.visible ? 0 : 1
                    }

                    SettingsTool {
                        id: undo

                        Accessible.name: `${lane.modelData.label}, reset to default`
                        anchors.centerIn: sign
                        size: 32
                        visible: lane.changed && over.hovered
                        icon: "restart_alt"
                        tip: "reset to never"
                        onClicked: SettingsState.reset(lane.key)
                    }

                    StyledText {
                        id: name

                        Accessible.ignored: true
                        x: sign.width + Appearance.padding.normal
                        anchors.verticalCenter: sign.verticalCenter
                        text: lane.modelData.label
                        font.weight: Font.DemiBold
                        color: lane.minutes > 0 ? Appearance.colour.text : Appearance.colour.textDim
                    }

                    AwayHandle {
                        Accessible.name: lane.modelData.label
                        Accessible.description: lane.text
                        x: root.label
                        width: root.track
                        height: 40
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: root.narrow ? 0 : 8
                        thumb: root.thumb
                        minutes: lane.minutes
                        text: Catalogue.sentence(lane.text)
                        times: root.times
                        onPut: (from, minutes) => root.put(from, lane.modelData.name, minutes)
                    }
                }
            }
        }
    }
}
