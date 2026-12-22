pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Column {
    id: root

    property var row: ({})
    property bool joinedAbove: false
    property bool joinedBelow: false
    property int few: 6
    property bool all: false

    readonly property var fields: [["pop", "chat_bubble", "pop-ups"], ["snd", "volume_up", "sound"], ["lock", "lock", "lock screen"]]
    readonly property var keys: Object.keys(Notifications.rules).concat(Notifications.candidates.filter(k => !Notifications.rules[k])).map(k => [Apps.nameFor(k), k]).sort((a, b) => a[0].localeCompare(b[0])).map(p => p[1])
    readonly property bool more: root.keys.length > root.few + 1

    width: parent ? parent.width : 0
    spacing: 2

    Repeater {
        id: apps

        model: root.more && !root.all ? root.keys.slice(0, root.few) : root.keys

        delegate: SettingsRowFrame {
            id: app

            required property string modelData
            required property int index

            readonly property var rule: Notifications.ruleAt(app.modelData)
            readonly property double mutedEnd: Notifications.mutedEnd(app.modelData)

            width: root.width
            card: true
            joinedAbove: app.index > 0 || root.joinedAbove
            joinedBelow: app.index < apps.count - 1 || root.more || root.joinedBelow
            interactive: false
            label: Apps.nameFor(app.modelData)
            detail: app.mutedEnd > 0 ? `muted until ${Notifications.endsAt(app.mutedEnd, Notifications.now)}` : ""
            detailColour: Appearance.colour.textDim
            detailLines: 2
            changed: !!Notifications.rules[app.modelData]
            resetTip: "reset to default"
            onResetAsked: Notifications.clearRule(app.modelData)
            onAsked: (x, y) => {
                if (app.changed)
                    SettingsView.askMenuAt(app, x, y, [
                        {
                            icon: "restart_alt",
                            label: "Reset to default",
                            run: () => Notifications.clearRule(app.modelData)
                        }
                    ], -1);
            }
            lead: Component {
                AppMark {
                    spec: AppIcons.markFor(app.modelData, "colour")
                    color: Appearance.colour.textDim
                }
            }

            SettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: app.mutedEnd > 0
                text: "Unmute"
                onClicked: Notifications.endMute(app.modelData)
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: root.fields

                    delegate: SettingsTool {
                        id: field

                        required property var modelData

                        readonly property bool held: app.mutedEnd > 0 && field.modelData[0] !== "lock"

                        Accessible.name: `${app.label}, ${field.modelData[2]}`
                        Accessible.checkable: true
                        size: SettingsLook.control
                        icon: field.modelData[1]
                        tip: field.modelData[2]
                        enabled: !field.held
                        on: !field.held && !!app.rule[field.modelData[0]]
                        onClicked: Notifications.setRule(app.modelData, {
                            [field.modelData[0]]: !app.rule[field.modelData[0]]
                        })
                    }
                }
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.more
        card: true
        joinedAbove: true
        joinedBelow: root.joinedBelow
        label: root.all ? "Show fewer" : `Show all ${root.keys.length}`
        onActivated: root.all = !root.all

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "expand_more"
            rotation: root.all ? 180 : 0
            color: Appearance.colour.textDim
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.keys.length === 0
        card: true
        joinedAbove: root.joinedAbove
        joinedBelow: root.joinedBelow
        interactive: false
        icon: "notifications_off"
        label: "No app has sent a notification yet"
    }
}
