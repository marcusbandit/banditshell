pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

MapBlock {
    id: root

    readonly property bool shows: SettingsState.v("widgetsOn")
    readonly property bool overWindows: SettingsState.v("widgetsShown") === "always"
    readonly property var keys: ["widgetClock", "widgetMedia", "widgetWeather", "widgetSystem", "widgetLimits", "widgetBuildQueue", "widgetActionRuns", "widgetReminders"].filter(k => Catalogue.ROW_BY_KEY[k])
    readonly property int columns: root.map.across > 700 ? 3 : 2
    readonly property int lines: Math.ceil(root.keys.length / root.columns)
    readonly property real cellWidth: (root.width - (root.columns - 1) * root.map.gap) / root.columns
    readonly property real cellHeight: (root.height - (root.lines - 1) * root.map.gap) / root.lines

    part: "widgets"
    plain: true
    present: root.shows
    leaves: Qt.point(1, 0)
    opened: Qt.rect(root.map.across * 0.24, root.map.gap, root.map.across * 0.76 - root.map.gap, root.map.down - root.map.gap * 2)

    SquircleRect {
        x: root.map.gap - root.x
        width: root.x - root.map.gap * 2
        height: root.height
        visible: opacity > 0
        opacity: root.focal > 0.5 && root.overWindows ? 1 : 0
        radius: root.radius
        color: Appearance.blend(root.map.empty, Appearance.colour.paper, 0.16)

        Icon {
            anchors.centerIn: parent
            name: "web_asset"
            size: 28
            color: Appearance.colour.textDim
        }
    }

    Repeater {
        model: root.keys

        delegate: SquircleRect {
            id: card

            required property string modelData
            required property int index

            readonly property var row: Catalogue.ROW_BY_KEY[card.modelData]
            readonly property bool on: root.shows && !!SettingsState.v(card.modelData)
            readonly property real small: (root.height - root.map.gap * 2) * 0.27
            readonly property bool early: card.index < 3
            readonly property real restY: card.index ? root.height - (3 - card.index) * card.small - (2 - card.index) * root.map.gap : 0
            readonly property real restHeight: card.index ? card.small : root.height - (card.small + root.map.gap) * 2
            readonly property real openX: (card.index % root.columns) * (root.cellWidth + root.map.gap)
            readonly property real openY: Math.floor(card.index / root.columns) * (root.cellHeight + root.map.gap)
            readonly property color own: card.on ? root.ink : Appearance.colour.text

            x: card.early ? card.openX * root.focal : card.openX
            y: card.early ? card.restY + (card.openY - card.restY) * root.focal : card.openY
            width: card.early ? root.width + (root.cellWidth - root.width) * root.focal : root.cellWidth
            height: card.early ? card.restHeight + (root.cellHeight - card.restHeight) * root.focal : root.cellHeight
            visible: opacity > 0
            opacity: card.early ? 1 : Math.max(0, root.focal * 2 - 1)
            radius: Math.min(root.radius, height / 3)
            color: root.focal < 0.5 ? root.skin : Qt.alpha(SettingsLook.pane, 0.25 + 0.61 * lit.value)
            stroke: root.focal < 0.5 ? root.outline : root.hot ? Appearance.colour.text : SettingsLook.line
            strokeWidth: root.focal < 0.5 ? root.outlineWidth : root.hot ? 3 : 2

            Follow {
                id: lit

                target: card.on ? 1 : 0.1
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            MapLabel {
                x: root.map.gap
                y: root.map.gap
                visible: card.index === 0 && opacity > 0
                opacity: 1 - root.focal * 2
                part: "widgets"
                named: root.map.named
                ink: root.ink
            }

            MapBar {
                map: root.map
                x: root.map.gap
                y: card.index ? (card.height - height) / 2 : card.height - height - root.map.gap
                visible: card.early && opacity > 0
                opacity: 1 - root.focal * 2
                width: (card.width - root.map.gap * 2) * ([0.9, 0.75, 0.5][card.index] ?? 0)
                color: root.faint
            }

            Column {
                anchors.centerIn: parent
                visible: opacity > 0
                opacity: root.focal * 2 - 1
                spacing: 4

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: card.height > 64
                    name: card.row.icon
                    fill: card.on ? 1 : 0
                    size: Math.min(34, card.height * 0.32)
                    color: card.own
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.map.named
                    width: Math.min(implicitWidth, card.width - 16)
                    text: card.modelData === "widgetWeather" && card.on ? `${Catalogue.labelOf(card.row)} ${SettingsState.v("weatherUnits") === "imperial" ? "70°F" : "21°C"}` : Catalogue.labelOf(card.row)
                    elide: Text.ElideRight
                    font.weight: Font.Bold
                    color: card.own
                }
            }
        }
    }
}
