pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.services
import "pages/widgets"
import "../catalogue.js" as Catalogue
import "../../../services/desk.js" as Layout
import "pages/widgets/shelf.js" as Shelf

MapBlock {
    id: root

    readonly property bool shows: SettingsState.v("widgetsOn")
    readonly property bool overWindows: SettingsState.v("widgetsShown") === "always"
    readonly property var on: root.shows ? Shelf.KEYS.filter(k => Catalogue.ROW_BY_KEY[k] && !!SettingsState.v(k) && (k !== "widgetWeather" || !!SettingsState.v("weatherShow"))) : []
    readonly property var picture: Shelf.picture(Desk.screens[root.map.screen] ?? null, root.on, root.map.aspect, Layout.standIn, Layout.fitted)

    part: "widgets"
    plain: true
    present: root.shows
    leaves: Qt.point(1, 0)
    opened: Qt.rect(0, 0, root.map.across, root.map.down)

    SquircleRect {
        readonly property real clear: Object.values(root.picture.spots).filter(r => r.x < 0.4).reduce((most, r) => Math.max(most, r.x + r.width), 0)
        readonly property real until: Object.values(root.picture.spots).filter(r => r.x >= 0.4).reduce((least, r) => Math.min(least, r.x), 1)

        x: clear * root.map.across + root.map.gap
        y: root.map.gap
        width: Math.max(0, until * root.map.across - root.map.gap - x)
        height: root.map.down - root.map.gap * 2
        visible: opacity > 0
        opacity: over.value * Math.max(0, root.focal * 2 - 1)
        radius: root.radius
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 1

        Follow {
            id: over

            target: root.overWindows && root.shows ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        Icon {
            anchors.centerIn: parent
            name: "web_asset"
            size: 28
            color: Appearance.colour.textDim
        }
    }

    Repeater {
        model: Shelf.KEYS

        delegate: SquircleRect {
            id: card

            required property string modelData
            required property int index

            readonly property string name: Shelf.DESK[card.modelData]
            readonly property var row: Catalogue.ROW_BY_KEY[card.modelData]
            readonly property var spot: root.picture.spots[card.name] ?? null
            readonly property bool on: !!card.spot
            readonly property bool waits: root.picture.waiting.indexOf(card.name) >= 0
            readonly property bool legible: card.name === "clock" || atWidth.value * root.map.across >= 56
            readonly property bool early: card.index < 3
            readonly property real small: (root.rest.height - root.map.gap * 2) * 0.27
            readonly property real restY: card.index ? root.rest.height - (3 - card.index) * card.small - (2 - card.index) * root.map.gap : 0
            readonly property real restHeight: card.index ? card.small : root.rest.height - (card.small + root.map.gap) * 2
            property rect home: Qt.rect(0.4, 0.4, 0.07, 0.2)

            function mix(shut: real, open: real): real {
                return card.early ? shut + (open - shut) * root.focal : open;
            }

            onSpotChanged: if (card.spot)
                card.home = Qt.rect(card.spot.x, card.spot.y, card.spot.width, card.spot.height)
            Component.onCompleted: if (card.spot)
                card.home = Qt.rect(card.spot.x, card.spot.y, card.spot.width, card.spot.height)

            x: card.mix(0, atX.value * root.map.across)
            y: card.mix(card.restY, atY.value * root.map.down)
            width: card.mix(root.rest.width, atWidth.value * root.map.across)
            height: card.mix(card.restHeight, atHeight.value * root.map.down)
            visible: opacity > 0
            opacity: card.early ? 1 - root.focal * (1 - there.value) : Math.max(0, root.focal * 2 - 1) * there.value
            radius: Math.min(root.radius, height / 3)
            color: root.skin
            stroke: hover.containsMouse || root.hot && root.focal < 0.5 ? Appearance.colour.text : SettingsLook.line
            strokeWidth: hover.containsMouse || root.hot && root.focal < 0.5 ? 2 : 1

            Follow {
                id: there

                target: !card.on ? 0 : card.waits ? 0.5 : 1
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Glide {
                id: atX

                target: card.home.x
            }

            Glide {
                id: atY

                target: card.home.y
            }

            Glide {
                id: atWidth

                target: card.home.width
            }

            Glide {
                id: atHeight

                target: card.home.height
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

            Icon {
                anchors.centerIn: parent
                visible: !card.legible && root.focal > 0.5
                name: card.row.icon
                fill: 1
                size: Math.max(8, Math.floor(Math.min(20, card.height * 0.7)))
                color: root.ink
            }

            WidgetFace {
                anchors.fill: parent
                anchors.margins: Math.max(4, Math.min(parent.width, parent.height) * 0.12)
                visible: opacity > 0 && card.legible
                opacity: root.focal * 2 - 1
                widget: card.name
                ink: root.ink
            }

            MouseArea {
                id: hover

                Accessible.role: Accessible.Button
                Accessible.name: Catalogue.labelOf(card.row)
                Accessible.ignored: !root.focused || !card.on
                Accessible.onPressAction: SettingsView.point(card.row)

                anchors.fill: parent
                enabled: root.focused && card.on
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SettingsView.point(card.row)
            }
        }
    }

    component Glide: Follow {
        speed: Appearance.animation.revealSpeed
        epsilon: 0.0005
        startsAtTarget: true
    }
}
