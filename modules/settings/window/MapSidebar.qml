pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window.pages.sidebar
import "../catalogue.js" as Catalogue

MapBlock {
    id: root

    readonly property string glance: SettingsState.v("sbGlance")
    readonly property bool wide: root.glance === "wide"
    readonly property real scaled: SettingsState.v("railWidth") / 26
    readonly property bool powered: SettingsState.v("sbBatt") && SettingsState.hasBattery
    readonly property bool timed: SettingsState.v("sbClock") !== "off"
    readonly property real slim: root.width / (root.wide ? 1 + 0.5 * root.focal : 1)
    readonly property real gap: Math.max(4, root.map.unit * 1.6)
    readonly property real letters: Math.max(7, Math.min(16, root.map.unit * 2.9))
    readonly property int marks: Math.round(3 + (SettingsState.v("persistent") - 3) * Math.max(root.focal, root.map.unit > 3 ? 1 : 0))

    part: "sidebar"
    present: SettingsState.v("sidebar") && Catalogue.screensWritten(SettingsState.v("barScreens"))[root.map.screen] !== false
    leaves: Qt.point(-1, 0)
    topRight: 0
    bottomRight: 0
    topLeft: root.map.corner
    bottomLeft: root.map.corner
    rest: Qt.rect(0, 0, Math.max(38, root.map.unit * 9 * (0.6 + 0.4 * root.scaled)), root.map.down)
    opened: Qt.rect(0, 0, Math.max(36, root.map.unit * 16 * root.scaled) * (root.wide ? 1.5 : 1), root.map.down)

    component Charge: SquircleRect {
        width: Math.max(8, root.slim * 0.26)
        height: Math.max(20, root.map.unit * 9)
        pill: "object"
        color: root.faint

        SquircleRect {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * 0.7
            pill: "object"
            color: root.ink
        }
    }

    component Line: Row {
        spacing: root.map.gap

        StyledText {
            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            visible: root.timed
            text: "10:09"
            font.weight: Font.Bold
            color: root.ink
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.powered
            name: "battery_5_bar"
            fill: 1
            size: 20
            color: root.ink
        }
    }

    Column {
        id: sign

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.map.gap
        visible: opacity > 0
        opacity: 1 - root.focal * 2
        spacing: root.gap

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.place.icon
            fill: 1
            size: Math.min(22, root.map.unit * 7)
            color: root.ink
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 1
            height: railName.implicitWidth
            visible: root.map.named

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

        readonly property real from: root.map.gap + root.focal * (head.y + head.height)
        readonly property real until: root.focal > 0.5 ? foot.y : root.height
        readonly property real each: Math.max(3, Math.min(root.slim * 0.28, (pips.until - pips.from - root.gap * 2) / (root.marks + 1) - pips.spacing))
        readonly property real centred: Math.max(pips.from + root.gap, Math.min(pips.until - height - root.gap, (root.height - height) / 2))

        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.height - height - root.map.gap) * (1 - root.focal) + pips.centred * root.focal
        spacing: Math.min(root.gap, root.map.unit * 1.4)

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
            model: root.map.subject === "colours" ? 0 : root.marks

            delegate: SquircleRect {
                required property int index

                width: pips.each
                height: index === 1 ? width * 2 : width
                pill: "object"
                color: index === 1 ? root.ink : root.faint
            }
        }
    }

    Item {
        id: open

        anchors.fill: parent
        visible: opacity > 0
        opacity: root.focal * 2 - 1

        Column {
            id: head

            anchors.horizontalCenter: parent.horizontalCenter
            y: root.map.gap
            spacing: root.gap

            RailClock {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.glance === "rail top"
                ink: root.ink
                size: root.letters
                small: root.letters * 0.86
            }

            Charge {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.glance === "rail top" && root.powered
            }

            RailTray {
                anchors.horizontalCenter: parent.horizontalCenter
                ink: root.ink
                room: root.map.down * (root.glance === "rail top" ? 0.26 : 0.3)
                most: Math.min(20, root.slim * 0.4)
                small: root.letters
            }
        }

        Column {
            id: foot

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.map.gap
            spacing: root.gap

            Repeater {
                model: [SettingsState.v("sbUpdate") === "always" ? "update" : SettingsState.v("sbUpdate") === "new" ? "system_update_alt" : "", SettingsState.v("sbSound") ? "mic" : ""].filter(Boolean)

                delegate: Icon {
                    required property string modelData

                    anchors.horizontalCenter: parent?.horizontalCenter
                    name: modelData
                    fill: 1
                    size: Math.min(20, root.slim * 0.4, root.map.unit * 5)
                    color: modelData === "mic" ? Appearance.colour.alarm : root.ink
                    opacity: modelData === "update" ? 0.5 : 1
                }
            }

            RailClock {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.glance === "rail" || root.wide
                wide: root.wide
                ink: root.ink
                size: root.letters
                small: root.letters * 0.86
            }

            Charge {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: (root.glance === "rail" || root.wide) && root.powered
            }
        }

        SquircleRect {
            visible: root.glance === "top" && line.width > 0
            x: root.width + (root.map.across - root.width - width) / 2
            y: root.map.gap
            width: line.width + root.map.gap * 2
            height: line.height + root.map.gap
            radius: height / 3
            color: root.skin

            Line {
                id: line

                anchors.centerIn: parent
            }
        }

        SquircleRect {
            visible: root.glance === "tabs" && tabs.width > 0
            x: root.width
            y: root.height - height - root.map.gap * 2
            width: tabs.width + root.map.gap * 2
            height: tabs.height + root.map.gap
            radius: root.radius
            topLeftRadius: 0
            bottomLeftRadius: 0
            color: root.skin

            Line {
                id: tabs

                anchors.centerIn: parent
            }
        }
    }
}
