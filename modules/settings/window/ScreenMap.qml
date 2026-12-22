pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.services
import "../catalogue.js" as Catalogue
import "../places.js" as Places

Item {
    id: root

    property string subject: ""
    property string pointed: ""
    property string recent: ""

    readonly property bool alone: root.subject !== "" && root.subject !== "colours"
    readonly property bool named: root.width >= SettingsLook.named - 20
    readonly property real foot: Math.round(root.height * 0.075)
    readonly property real bezel: Math.max(6, Math.round(root.height * 0.018))
    readonly property real across: glass.width
    readonly property real down: glass.height
    readonly property real unit: glass.height / 100
    readonly property real zoom: glass.width / 1600
    readonly property real corner: Math.max(8, root.height * 0.02)
    property real aspect: 16 / 9
    readonly property color casing: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.ink, 0.35)
    readonly property color stand: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.text, 0.2)
    readonly property color empty: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.06)
    readonly property real gap: Math.max(6, root.unit * 2.6)
    readonly property real titled: Math.max(30, root.unit * 9)
    readonly property string screen: Settings.screenName
    readonly property real labelX: launcher.start
    readonly property real labelRoom: launcher.room
    readonly property real labelEnd: quick.rest.x - root.gap

    readonly property var openRows: {
        const place = Places.PLACE_BY_ID[root.subject];
        const out = [];
        for (const section of place?.sections ?? [])
            if (SettingsView.sectionOpen(place.id, section.title))
                for (const row of section.rows) {
                    if (!row || !Catalogue.present(row, SettingsState) || !Catalogue.present(row.group, SettingsState))
                        continue;
                    out.push(row);
                    if (row.layer && (row.kind !== "toggle" || SettingsState.v(row.k)))
                        out.push(...row.layer);
                }
        return out;
    }

    readonly property var drawn: ({
            sidebar: ["sidebar", "railWidth", "sbGlance", "iconMode", "persistent", "barScreens", "sbClock", "sbClockSize", "sbDate", "sbUpdate", "sbSound", "sbBatt", "tray", "trayMax"],
            launcher: ["concept", "searchAt", "launcherIcon", "launcherW", "listPinned", "listRecents"],
            notifications: ["notifPlace", "notifTimeout", "notifPopups", "alerts", "dnd", "dndNightly", "dndAlarms", "dndUrgent", "nightFrom", "nightTo", "alertSet", "alertVol", "islandWidth", "islandList", "islandMusic", "islandDownloads", "islandLevels", "islandShots", "islandCopied", "islandPrivacy", "islandBluetooth", "islandWifi"],
            widgets: ["widgetsOn", "widgetsShown", "widgetClock", "widgetWeather", "widgetMedia", "widgetSystem", "widgetLimits", "widgetBuildQueue", "widgetActionRuns", "widgetReminders", "weatherShow", "weatherUnits"],
            windows: ["follow", "rounding", "power", "border", "gapsIn", "borderSize", "pushBorders", "layout", "anim", "workspaceSlide", "edgeLift", "dropMode", "followSent", "fullscreenEdge", "roundOuter", "bare", "menuW"],
            wallpaper: ["wallOn", "wallAnim", "wallTransition", "wallReveal"],
            quick: ["quickHidden", "quickOrder", "arcEdge", "quickSliders", "quickEdge", "quickEdgeLength", "quickLinger", "arcSize", "arcSounds"],
            colours: ["scheme", "oled", "fontBase", "largerText", "font", "iconFont", "iconScale", "accent", "hues", "surface", "surfaceAlpha"]
        })

    readonly property bool told: {
        if (!root.recent || root.subject === "")
            return false;
        if (!root.drawn[root.subject])
            return false;
        return !root.drawn[root.subject].includes(root.recent) && !(root.subject === "launcher" && launcher.results.some(r => r.key === root.recent));
    }

    signal picked(string part)
    signal cleared

    onSubjectChanged: root.recent = ""

    Connections {
        target: SettingsState

        function onChangesChanged(): void {
            const last = SettingsState.changes[0];
            if (!last || Date.now() - last.t > 1000)
                return;
            root.recent = last.k;
            forget.restart();
        }
    }

    Timer {
        id: forget

        interval: 5000
        onTriggered: root.recent = ""
    }

    Item {
        width: parent.width
        height: root.foot
        y: root.height - height

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.height * 0.16
            height: parent.height
            radius: 0
            color: root.stand
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: root.height * 0.42
            height: Math.max(5, root.height * 0.016)
            pill: "object"
            color: root.stand
        }
    }

    SquircleRect {
        id: casing

        width: root.width
        height: root.height - root.foot
        radius: Math.max(14, root.height * 0.035)
        color: root.casing
        stroke: SettingsLook.line
        strokeWidth: 1
    }

    SquircleRect {
        x: root.bezel
        y: root.bezel
        width: glass.width
        height: glass.height
        radius: root.corner
        color: root.empty
    }

    Item {
        id: glass

        x: root.bezel
        y: root.bezel
        width: casing.width - root.bezel * 2
        height: casing.height - root.bezel * 2
        clip: true

        MouseArea {
            Accessible.role: Accessible.Button
            Accessible.name: "Back"
            Accessible.ignored: !root.alone
            Accessible.onPressAction: root.cleared()

            anchors.fill: parent
            enabled: root.alone
            cursorShape: Qt.PointingHandCursor
            onClicked: root.cleared()
        }

        MapWallpaper {
            id: wallpaper

            map: root
        }

        MapSidebar {
            id: sidebar

            map: root
        }

        MapWindows {
            id: windows

            map: root
            rest: Qt.rect(sidebar.rest.width + root.gap, root.gap, root.across * 0.27, root.down - root.gap * 2)
        }

        MapLauncher {
            id: launcher

            readonly property real start: windows.rest.x + windows.rest.width + root.gap
            readonly property real room: widgets.rest.x - root.gap - launcher.start
            readonly property real wide: Math.min(launcher.room, root.across * 0.34)

            map: root
            rest: Qt.rect(launcher.start + (launcher.room - launcher.wide) / 2, root.down * 0.26, launcher.wide, root.down * 0.46)
        }

        MapNotifications {
            id: notifications

            readonly property real broad: Math.min(launcher.room, Math.max(bell.full + root.gap * 2, root.across * 0.22))

            map: root
            rest: Qt.rect(notifications.island ? launcher.start + (launcher.room - notifications.broad) / 2 : root.across - notifications.broad, 0, notifications.broad, Math.max(34, root.unit * 12))

            MapLabel {
                id: bell

                visible: false
                part: "notifications"
                named: root.named
            }
        }

        MapWidgets {
            id: widgets

            readonly property real fromTop: notifications.island ? root.gap : notifications.rest.height + root.gap

            map: root
            rest: Qt.rect(root.across * 0.78 - root.gap, widgets.fromTop, root.across * 0.22, root.down * 0.62 - widgets.fromTop)
        }

        MapQuick {
            id: quick

            readonly property real wide: root.unit * 18 + (root.named ? word.full + root.gap * 1.5 : 0)
            readonly property real tall: root.unit * 36
            readonly property real broad: Math.max(root.unit * 20, root.named ? word.full + root.gap * 2 : 0)

            map: root
            rest: quick.arc ? Qt.rect(root.across - quick.wide, root.down - quick.tall - root.gap * 0.6, quick.wide, quick.tall) : Qt.rect(root.across - quick.broad, root.down * 0.68, quick.broad, root.down * 0.32 - root.gap)

            MapLabel {
                id: word

                visible: false
                part: "quick"
                named: root.named
            }
        }

        MapPlace {
            anchors.fill: parent
            map: root
        }

        Rectangle {
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.subject === "screens" ? 0.6 * (1 - SettingsState.v("level") / 100) : 0
            color: "black"
        }

        Rectangle {
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.subject === "screens" ? 0.35 * SettingsState.v("warmth") / 100 : 0
            color: SettingsLook.orange
        }

        MapFact {
            id: chip

            readonly property var last: SettingsState.changes[0] ?? null
            readonly property var row: Catalogue.ROW_BY_KEY[chip.last?.k ?? ""] ?? null

            anchors.horizontalCenter: parent.horizontalCenter
            y: root.down - (height + root.gap * 1.5) * told.value
            visible: told.value > 0.01
            icon: chip.row?.icon ?? "tune"
            text: chip.last ? `${Catalogue.sentence(String(chip.last.label))}: ${Catalogue.sentence(String(chip.last.to))}` : ""
            loud: true
            ink: Appearance.colour.text
            hue: Appearance.colour.surfaceSolid
            room: root.across - root.gap * 4
        }

        Follow {
            id: told

            target: root.told ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: 0.004
        }
    }
}
