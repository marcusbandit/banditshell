pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings

StagePart {
    id: root

    property bool unfolded: false

    readonly property var bar: Config.values.sidebar
    readonly property bool shown: SettingsState.v("sidebar")
    readonly property string glance: root.bar.glance
    readonly property bool onRail: root.glance === "rail" || root.glance === "rail top" || root.glance === "wide"
    readonly property real mark: Math.max(3, Math.round(Appearance.sizes.railMarkWidth * 0.27))
    readonly property int active: Math.max(1, Hypr.activeId)
    readonly property int slots: Math.max(root.bar.workspaces.persistent, Math.min(10, root.active))
    readonly property var limits: ["agentLimitsClaude", "agentLimitsAntigravity", "agentLimitsCodex"].filter(k => SettingsState.v(k))
    readonly property real textSize: root.bar.clock.size === "small" ? Appearance.font.size.small : Appearance.font.size.normal

    part: "sidebar"
    width: across.value
    presence: root.shown ? 1 : 0.3

    Follow {
        id: across

        target: root.unfolded ? Appearance.sizes.sidebarWidth : Appearance.sizes.railWidth
        speed: Appearance.animation.revealSpeed
        epsilon: 0.5
        startsAtTarget: true
    }

    WallClock {
        id: now

        precision: WallClock.Minutes
    }

    Column {
        anchors.centerIn: parent
        visible: !root.unfolded
        spacing: Math.round(root.mark * 1.6)

        Repeater {
            model: root.slots

            delegate: SquircleRect {
                id: pip

                required property int index

                readonly property bool on: pip.index + 1 === root.active

                anchors.horizontalCenter: parent.horizontalCenter
                width: root.mark * (pip.on ? 2 : 1)
                height: root.mark * (pip.on ? 2.6 : 1)
                pill: "object"
                color: pip.on ? Appearance.colour.chosen : pip.index < 3 ? Appearance.colour.textDim : Appearance.colour.fillStrong
            }
        }
    }

    Column {
        anchors.centerIn: parent
        visible: root.unfolded
        spacing: root.bar.workspaces.gap

        Repeater {
            model: root.slots

            delegate: SquircleRect {
                id: plate

                required property int index

                readonly property bool on: plate.index + 1 === root.active
                readonly property var app: root.stage.apps[plate.index] ?? null

                anchors.horizontalCenter: parent.horizontalCenter
                width: root.bar.workspaces.slot
                height: width
                radius: Appearance.rounding.normal * 0.7
                color: plate.on ? Appearance.colour.chosen : plate.app ? Appearance.colour.fillStrong : Appearance.colour.fill

                AppMark {
                    anchors.centerIn: parent
                    visible: !!plate.app
                    size: Appearance.font.iconSize
                    spec: plate.app ? AppIcons.markFor(plate.app.id, root.bar.workspaces.iconMode) : ""
                    color: plate.on ? Appearance.colour.onChosen : Appearance.colour.textDim
                }
            }
        }

        Repeater {
            model: root.bar.workspaces.specials.length > 0 ? 1 : 0

            delegate: Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "stacks"
                color: Appearance.colour.textDim
            }
        }
    }

    Column {
        id: clock

        x: (root.width - width) / 2
        y: root.glance === "rail top" ? Appearance.padding.large : foot.y - height - Appearance.padding.large
        visible: root.onRail || root.unfolded
        spacing: Appearance.padding.normal

        readonly property bool oneLine: root.bar.clock.style === "one line"
        readonly property string dated: root.bar.clock.date === "off" ? "" : root.bar.clock.date === "day" ? Qt.formatDateTime(now.date, "d") : Qt.formatDateTime(now.date, "d MMM").toUpperCase()

        Repeater {
            model: {
                if (root.bar.clock.style === "off")
                    return [];
                const time = [TimeFormat.hourPart(now.date), TimeFormat.minutePart(now.date)];
                return clock.oneLine ? [[TimeFormat.time(now.date, false), true], [clock.dated, false]].filter(t => t[0]) : time.map(t => [t, true]).concat(clock.dated ? clock.dated.split(" ").map(t => [t, false]) : []);
            }

            delegate: Item {
                id: word

                required property var modelData

                anchors.horizontalCenter: parent.horizontalCenter
                width: clock.oneLine ? ink.implicitHeight : ink.implicitWidth
                height: clock.oneLine ? ink.implicitWidth : ink.implicitHeight

                StageText {
                    id: ink

                    anchors.centerIn: parent
                    rotation: clock.oneLine ? -90 : 0
                    text: word.modelData[0]
                    font.pixelSize: word.modelData[1] ? root.textSize : Appearance.font.size.small
                    color: word.modelData[1] ? Appearance.colour.text : Appearance.colour.textDim
                }
            }
        }
    }

    Column {
        id: foot

        x: (root.width - width) / 2
        y: root.height - height - Appearance.padding.large
        spacing: Appearance.padding.normal

        readonly property real mark: Math.min(Appearance.font.iconSize, root.width - 4)

        Repeater {
            model: SettingsState.v("agentLimitsSidebar") ? root.limits : []

            delegate: SquircleRect {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(4, Math.round(root.width * 0.3))
                height: ({
                        small: 18,
                        normal: 28,
                        tall: 42,
                        huge: 64
                    })[SettingsState.v("agentLimitsSize")] ?? 28
                pill: "object"
                color: Appearance.colour.fillStrong

                SquircleRect {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * 0.6
                    pill: "object"
                    color: Appearance.colour.text
                }
            }
        }

        Repeater {
            model: [["system_update_alt", root.bar.update === "always" || root.bar.update === "new" && SettingsState.updateReady], ["volume_up", root.bar.status.sound], ["battery_full", root.bar.status.battery && SettingsState.hasBattery]].filter(p => p[1])

            delegate: Icon {
                required property var modelData

                anchors.horizontalCenter: parent?.horizontalCenter
                name: modelData[0]
                fill: 1
                size: foot.mark
                color: Appearance.colour.textDim
            }
        }
    }
}
