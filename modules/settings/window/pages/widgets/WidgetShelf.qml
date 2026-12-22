pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue
import "../../../../../services/desk.js" as Layout
import "shelf.js" as Shelf

Item {
    id: root

    property var row: ({})

    readonly property var drawers: ({
            widgetClock: {
                title: "Clock",
                refs: ["w:clocks", "rightForward"]
            },
            widgetWeather: {
                title: "Weather",
                refs: ["weatherPlace", "weatherUnits", "weatherMinutes", "weatherShow"]
            },
            widgetBuildQueue: {
                title: "Build queue",
                refs: ["buildQueueUrl"]
            },
            widgetActionRuns: {
                title: "GitHub Actions",
                refs: ["actionRepos"]
            }
        })
    readonly property var opened: Shelf.KEYS.filter(k => root.drawers[k] && SettingsView.sectionOpen("widgets", root.drawers[k].title))
    property string current: ""

    readonly property var desk: Desk.screens[Settings.screenName] ?? null
    readonly property var standing: root.desk ? Layout.order(root.desk.items) : []
    property var known: []
    property var order: Shelf.KEYS

    property string carried: ""
    property point pull: Qt.point(0, 0)
    readonly property string aim: {
        if (!root.carried)
            return "";
        const mine = root.spotOf(root.carried);
        const x = mine.x + root.pull.x + root.cell / 2;
        const y = mine.y + root.pull.y + root.tall / 2;
        return root.order.find(k => {
            const at = root.spotOf(k);
            return k !== root.carried && root.placed(k) && x >= at.x && x < at.x + root.cell && y >= at.y && y < at.y + root.tall;
        }) ?? "";
    }

    readonly property int across: root.width < 520 ? 2 : root.width < 680 ? 3 : 4
    readonly property real gap: SettingsLook.gap
    readonly property real cell: (root.width - (root.across - 1) * root.gap) / root.across
    readonly property real tall: Math.round(Math.min(210, root.cell * 1.06))
    readonly property int openLine: root.current ? Math.floor(root.order.indexOf(root.current) / root.across) : -1

    function placed(key: string): bool {
        return !!root.standing && root.standing.includes(Shelf.DESK[key]);
    }

    function spotOf(key: string): point {
        const at = root.order.indexOf(key);
        const line = Math.floor(at / root.across);
        return Qt.point(at % root.across * (root.cell + root.gap), line * (root.tall + root.gap) + (line > root.shutLine ? drawer.height : 0));
    }

    property int shutLine: 0

    onOpenLineChanged: if (root.openLine >= 0)
        root.shutLine = root.openLine

    onOpenedChanged: Qt.callLater(root.follow)

    function follow(): void {
        const fresh = root.opened.find(k => k !== root.current);
        const old = root.current;
        if (fresh) {
            root.current = fresh;
            if (root.opened.includes(old))
                SettingsView.setSection("widgets", root.drawers[old].title, false);
        } else if (!root.opened.includes(old))
            root.current = "";
    }

    onStandingChanged: root.sort()
    Component.onCompleted: root.sort()

    function sort(): void {
        if (!root.standing)
            return;
        const settled = root.known.length === 0 || Shelf.sameSet(root.known, root.standing);
        root.known = root.standing;
        if (settled && root.standing.length)
            root.order = Shelf.ordered(root.order, root.order, root.standing);
    }

    function land(): void {
        const from = root.carried;
        const to = root.aim;
        root.carried = "";
        root.pull = Qt.point(0, 0);
        if (from && to && root.desk)
            Desk.arrange(Settings.screenName, Layout.moveInto(root.desk.items, Shelf.DESK[from], Shelf.DESK[to], root.desk.gap));
    }

    height: Math.ceil(root.order.length / root.across) * (root.tall + root.gap) - root.gap + drawer.height

    Repeater {
        model: Shelf.KEYS

        delegate: WidgetTile {
            id: tile

            required property string modelData

            readonly property point spot: root.spotOf(tile.modelData)
            readonly property bool held: root.carried === tile.modelData

            x: tile.held ? tile.spot.x + root.pull.x : atX.value
            y: tile.held ? tile.spot.y + root.pull.y : atY.value
            z: tile.held ? 2 : atX.settled ? 0 : 1
            width: root.cell
            height: root.tall
            row: Catalogue.ROW_BY_KEY[tile.modelData]
            tunable: !!root.drawers[tile.modelData]
            tuned: root.current === tile.modelData
            aimed: root.aim === tile.modelData
            movable: root.placed(tile.modelData) && root.standing.length > 1
            onTuneAsked: SettingsView.setSection("widgets", root.drawers[tile.modelData].title, !tile.tuned)
            onCarried: (x, y) => {
                root.carried = tile.modelData;
                root.pull = Qt.point(x, y);
            }
            onDropped: {
                atX.value = tile.x;
                atY.value = tile.y;
                root.land();
            }

            Follow {
                id: atX

                target: tile.spot.x
                speed: Appearance.animation.revealSpeed
                startsAtTarget: true
            }

            Follow {
                id: atY

                target: tile.spot.y
                speed: drawer.moving ? 1000 : Appearance.animation.revealSpeed
                startsAtTarget: true
            }
        }
    }

    Item {
        id: drawer

        readonly property bool moving: !unroll.settled

        y: (root.shutLine + 1) * (root.tall + root.gap)
        width: root.width
        height: unroll.value * (rows.height + root.gap)
        visible: height > 0.5
        clip: unroll.value < 1

        Follow {
            id: unroll

            target: root.current ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        PageRows {
            id: rows

            property string shown: ""

            width: root.width
            refs: root.drawers[rows.shown]?.refs ?? []

            Connections {
                target: root

                function onCurrentChanged(): void {
                    if (root.current)
                        rows.shown = root.current;
                }
            }

            Component.onCompleted: rows.shown = root.current
        }
    }
}
