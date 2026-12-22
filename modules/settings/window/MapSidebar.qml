pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

MapBlock {
    id: root

    readonly property string glance: SettingsState.v("sbGlance")
    readonly property bool railed: ["rail", "rail top", "wide"].includes(root.glance)
    readonly property real scaled: SettingsState.v("railWidth") / 26
    readonly property bool coloured: SettingsState.v("iconMode") === "colour"
    readonly property string clock: SettingsState.v("sbClock")
    readonly property string date: ({
            "day and month": "14 Oct",
            day: "14"
        })[SettingsState.v("sbDate")] ?? ""
    readonly property real slim: root.width / (root.glance === "wide" ? 1 + 0.9 * root.focal : 1)
    readonly property real gap: Math.max(4, root.map.unit * 1.6)
    readonly property int apps: Math.round(3 + (SettingsState.v("persistent") - 3) * Math.max(root.focal, root.map.unit > 3 ? 1 : 0))
    readonly property var paints: ["launcher", "widgets", "quick", "notifications", "windows"].map(p => SettingsLook.hueOf(p))

    part: "sidebar"
    present: SettingsState.v("sidebar")
    leaves: Qt.point(-1, 0)
    topRight: 0
    bottomRight: 0
    topLeft: root.map.corner
    bottomLeft: root.map.corner
    rest: Qt.rect(0, 0, Math.max(38, root.map.unit * 9 * (0.6 + 0.4 * root.scaled)), root.map.down)
    opened: Qt.rect(0, 0, Math.max(44, root.map.unit * 18 * root.scaled) * (root.glance === "wide" ? 1.9 : 1), root.map.down)

    component Time: Column {
        id: time

        property real room: 100
        property bool stacked: root.clock === "stacked" && root.glance !== "wide"
        property color ink: root.ink

        spacing: 0

        MapText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.clock !== "off"
            text: time.stacked ? "10" : "10:09"
            big: SettingsState.v("sbClockSize") === "large"
            room: time.room
            tall: root.map.unit * 7
            ink: time.ink
        }

        MapText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.clock !== "off" && time.stacked
            text: "09"
            big: SettingsState.v("sbClockSize") === "large"
            room: time.room
            ink: time.ink
        }

        MapText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.date !== ""
            text: root.date
            room: time.room
            tall: root.map.unit * 5
            ink: time.ink
        }
    }

    Column {
        id: top

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.map.gap
        spacing: root.gap

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.place.icon
            fill: 1
            size: Math.min(22, root.map.unit * 7)
            color: root.ink
        }

        Time {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.focal > 0.5 && root.glance === "rail top"
            room: root.width * 0.8
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 1
            height: railName.implicitWidth * (1 - root.focal)
            visible: root.map.named && root.focal < 0.99
            opacity: 1 - root.focal * 2

            StyledText {
                id: railName

                Accessible.ignored: true
                anchors.centerIn: parent
                rotation: -90
                text: root.place.name
                font.weight: Font.Bold
                color: root.ink
            }
        }
    }

    Column {
        id: pips

        readonly property real room: foot.y - top.y - top.height - root.gap * 3
        readonly property int most: root.apps + (root.focal > 0.5 && SettingsState.v("specialsShown") ? 1 : 0)
        readonly property real each: Math.max(4, Math.min(root.slim * (0.28 + 0.14 * root.focal), pips.room / (pips.most + 1) - pips.spacing))

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.focal > 0.5 ? top.y + top.height + root.gap * 1.5 : root.height - height - root.map.gap
        spacing: root.gap

        Repeater {
            model: root.map.subject === "colours" ? [["wifi", Appearance.hue.network], ["bluetooth", Appearance.hue.bluetooth], ["volume_up", Appearance.hue.sound]] : []

            delegate: Icon {
                required property var modelData

                name: modelData[0]
                fill: 1
                size: Math.min(20 * SettingsState.v("iconScale"), root.width * 0.7)
                color: Appearance.huedAtRest ? modelData[1] : root.ink
            }
        }

        Repeater {
            model: root.map.subject === "colours" ? 0 : root.apps

            delegate: SquircleRect {
                required property int index

                x: (pips.each - width) / 2
                width: pips.each
                height: index === 1 ? width * 2 : width
                radius: width * 0.32
                color: index === 1 ? root.ink : root.coloured && root.present && root.focal > 0.5 ? root.paints[index % root.paints.length] : root.faint
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.focal > 0.5 && SettingsState.v("specialsShown")
            width: pips.each
            height: pips.each

            Icon {
                anchors.centerIn: parent
                name: "stacks"
                fill: 1
                size: parent.width
                color: root.ink
            }
        }
    }

    Column {
        id: foot

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.map.gap
        visible: opacity > 0
        opacity: Math.max(0, root.focal * 2 - 1)
        spacing: root.gap

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: SettingsState.v("tray")
            columns: 3
            spacing: Math.max(2, root.slim * 0.06)

            Repeater {
                model: SettingsState.v("trayMax")

                delegate: SquircleRect {
                    width: Math.min(root.slim * 0.17, root.map.unit * 2.4)
                    height: width
                    pill: "object"
                    color: root.ink
                }
            }
        }

        Repeater {
            model: [["sbUpdate", "update"], ["sbSound", "volume_up"], ["sbBatt", "battery_5_bar"]].filter(i => SettingsState.v(i[0]))

            delegate: Icon {
                required property var modelData

                anchors.horizontalCenter: parent.horizontalCenter
                name: modelData[1]
                fill: 1
                size: Math.min(26, root.slim * 0.42, root.map.unit * 5.5)
                color: root.ink
            }
        }

        Time {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.glance === "rail" || root.glance === "wide"
            room: root.width * 0.8
        }
    }

    SquircleRect {
        visible: root.focal > 0.5 && root.glance === "top"
        opacity: root.focal
        x: root.width + (root.map.across - root.width - width) / 2
        y: root.map.gap
        width: bar.width + root.map.gap * 2
        height: bar.height + root.map.gap
        radius: height / 3
        color: root.skin

        Row {
            id: bar

            anchors.centerIn: parent
            spacing: root.map.gap

            Time {
                stacked: false
                room: root.map.unit * 24
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "battery_5_bar"
                fill: 1
                size: 24
                color: root.ink
            }
        }
    }

    Column {
        visible: root.focal > 0.5 && root.glance === "tabs"
        opacity: root.focal
        x: root.width
        y: root.height - height - root.map.gap * 2
        spacing: root.gap

        SquircleRect {
            width: tab.width + root.map.gap * 2
            height: tab.height + root.map.gap
            topLeftRadius: 0
            bottomLeftRadius: 0
            topRightRadius: root.radius
            bottomRightRadius: root.radius
            color: root.skin

            Time {
                id: tab

                anchors.centerIn: parent
                stacked: false
                room: root.map.unit * 24
            }
        }

        SquircleRect {
            width: 24 + root.map.gap * 2
            height: 24 + root.map.gap
            topLeftRadius: 0
            bottomLeftRadius: 0
            topRightRadius: root.radius
            bottomRightRadius: root.radius
            color: root.skin

            Icon {
                anchors.centerIn: parent
                name: "battery_5_bar"
                fill: 1
                size: 24
                color: root.ink
            }
        }
    }
}
