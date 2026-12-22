import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property real topInset: 0
    property real bottomInset: 0
    property real tabsReach: 0

    signal clockRequested(bool deliberate)
    signal calendarRequested(bool deliberate)

    readonly property string place: Config.values.sidebar.glance
    readonly property bool inRail: root.place === "rail" || root.place === "rail top"
    readonly property bool atHead: root.place === "rail top"
    readonly property bool clockShown: Config.values.sidebar.clock.style !== "off"
    readonly property bool oneLine: Config.values.sidebar.clock.style === "one line"
    readonly property real timeSize: Config.values.sidebar.clock.size === "small" ? Appearance.font.size.small : Appearance.font.size.normal
    readonly property string dateStyle: Config.values.sidebar.clock.date
    readonly property bool dateShown: root.clockShown && root.dateStyle !== "off"
    readonly property bool dayOnly: root.dateStyle === "day"

    readonly property BatteryGlance battery: BatteryGlance {}

    readonly property bool footInUse: (stack.visible && !root.atHead) || wide.visible || root.tabsReach > 0
    readonly property real headEdge: stack.visible && root.atHead ? stack.y + stack.height : 0
    readonly property Item timeItem: stack.visible ? (stackedTime.visible ? stackedTime : sidewaysTime.visible ? sidewaysTime : null) : wide.visible && wideTime.visible ? wideTime : null
    readonly property Item dateItem: stack.visible ? (stackedDate.visible ? stackedDate : sidewaysDate.visible ? sidewaysDate : null) : null

    readonly property real topEdge: stack.visible && !root.atHead ? stack.y : wide.visible ? wide.y : root.height - root.tabsReach

    function footY(column: Item): real {
        return root.height - root.bottomInset - column.height;
    }

    WallClock {
        id: clock

        precision: WallClock.Minutes
    }

    Follow {
        id: level

        target: Math.max(0, Math.min(1, root.battery.level))
        speed: Appearance.animation.trackSpeed
        epsilon: 0.001
    }

    Column {
        id: stack

        x: Math.round((root.width - width) / 2)
        y: Math.round(root.atHead ? root.topInset : root.footY(stack))
        spacing: Appearance.padding.large
        visible: root.inRail && (root.clockShown || root.battery.shown)

        Column {
            id: stackedTime

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            visible: root.clockShown && !root.oneLine

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeFormat.hourPart(clock.date)
                Accessible.ignored: true
                font.pixelSize: root.timeSize
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeFormat.minutePart(clock.date)
                Accessible.ignored: true
                font.pixelSize: root.timeSize
            }
        }

        Item {
            id: sidewaysTime

            anchors.horizontalCenter: parent.horizontalCenter
            width: sideways.implicitHeight
            height: sideways.implicitWidth
            visible: root.clockShown && root.oneLine

            StyledText {
                id: sideways

                Accessible.ignored: true

                anchors.centerIn: parent
                text: TimeFormat.time(clock.date, false)
                font.pixelSize: root.timeSize
                rotation: -90
            }
        }

        Column {
            id: stackedDate

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            visible: root.dateShown && !root.oneLine

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "d")
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.small
                color: Appearance.colour.textFaint
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !root.dayOnly
                text: Qt.formatDateTime(clock.date, "MMM").toUpperCase()
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.small
                color: Appearance.colour.textFaint
            }
        }

        Item {
            id: sidewaysDate

            anchors.horizontalCenter: parent.horizontalCenter
            width: sidewaysDateText.implicitHeight
            height: sidewaysDateText.implicitWidth
            visible: root.dateShown && root.oneLine

            StyledText {
                id: sidewaysDateText

                Accessible.ignored: true

                anchors.centerIn: parent
                text: root.dayOnly ? Qt.formatDateTime(clock.date, "d") : Qt.formatDateTime(clock.date, "d MMM").toUpperCase()
                font.pixelSize: Appearance.font.size.small
                color: Appearance.colour.textFaint
                rotation: -90
            }
        }

        Column {
            id: cell

            readonly property real barWidth: Math.max(4, Math.round(Appearance.sizes.railWidth * 0.36))

            Accessible.role: Accessible.Graphic
            Accessible.name: `Battery ${root.battery.percent}%${root.battery.charging ? ", charging" : ""}`

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Appearance.padding.small / 2
            visible: root.battery.shown

            SquircleRect {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(2, Math.round(cell.barWidth / 2))
                height: Math.max(2, Math.round(cell.barWidth / 3))
                radius: 1
                color: gauge.color
            }

            SquircleRect {
                id: gauge

                anchors.horizontalCenter: parent.horizontalCenter
                width: cell.barWidth
                height: Appearance.font.line.normal * 4
                pill: "object"
                color: root.battery.low ? Appearance.withAlpha(Appearance.colour.warning, 0.3) : Appearance.colour.fillStronger

                SquircleRect {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Math.max(gauge.width, gauge.height * level.value)
                    pill: "object"
                    color: root.battery.colour
                }
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.battery.percent
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.small
                color: root.battery.labelColour
            }
        }
    }

    Column {
        id: wide

        x: Math.round((root.width - width) / 2)
        y: Math.round(root.footY(wide))
        spacing: Appearance.padding.normal
        visible: root.place === "wide" && (root.clockShown || root.battery.shown)

        Column {
            id: wideTime

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            visible: root.clockShown

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeFormat.hourPart(clock.date)
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.normal
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeFormat.minutePart(clock.date)
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.normal
            }
        }

        BatteryReading {
            anchors.horizontalCenter: parent.horizontalCenter
            stacked: true
        }
    }

    Item {
        id: timePress

        Accessible.role: Accessible.Button
        Accessible.name: `Clock, ${TimeFormat.time(clock.date, false)}`
        Accessible.onPressAction: if (timePress.enabled && timePress.visible)
            root.clockRequested(true)

        x: 0
        y: root.timeItem ? root.timeItem.parent.y + root.timeItem.y : 0
        width: root.width
        height: root.timeItem?.height ?? 0
        visible: root.timeItem !== null

        TapHandler {
            cursorShape: Qt.PointingHandCursor
            onTapped: root.clockRequested(true)
        }
    }

    Item {
        id: datePress

        Accessible.role: Accessible.Button
        Accessible.name: `Calendar, ${TimeFormat.dateText(clock.date, "headline")}`
        Accessible.onPressAction: if (datePress.enabled && datePress.visible)
            root.calendarRequested(true)

        x: 0
        y: root.dateItem ? root.dateItem.parent.y + root.dateItem.y : 0
        width: root.width
        height: root.dateItem?.height ?? 0
        visible: root.dateItem !== null

        TapHandler {
            cursorShape: Qt.PointingHandCursor
            onTapped: root.calendarRequested(true)
        }
    }
}
