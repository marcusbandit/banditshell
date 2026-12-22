pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "pages/notifications"
import "pages/notifications/night.js" as Night
import "../catalogue.js" as Catalogue

MapBlock {
    id: root

    readonly property bool island: SettingsState.v("notifPlace") === "island"
    readonly property bool quiet: SettingsState.v("dnd")
    readonly property int most: SettingsState.v("notifPopups")
    readonly property real wide: root.island ? SettingsState.v("islandWidth") * root.map.zoom * 1.25 : root.map.across * 0.42
    readonly property real each: Math.min(root.map.unit * 17, (root.map.down - root.map.gap * 2) / root.most - root.between)
    readonly property real between: Math.max(3, root.map.unit * 1.5)
    readonly property var notices: ["islandMusic", "islandDownloads", "islandLevels", "islandShots", "islandCopied", "islandPrivacy", "islandBluetooth", "islandWifi"].filter(k => SettingsState.v(k))
    readonly property bool islandShown: root.focal > 0.5 && !root.island && (root.map.recent.startsWith("island") || root.map.openRows.some(r => r.k === "islandWidth"))
    readonly property string modeIcon: SettingsState.v("mode") === "none" ? "" : Catalogue.MODES.find(m => m.id === SettingsState.v("mode"))?.icon ?? ""
    readonly property bool heard: !!SettingsState.v("alerts") && SettingsState.v("alertVol") > 0
    readonly property var signs: [
        [!!root.modeIcon, root.modeIcon],
        [!!SettingsState.v("dndNightly"), "bedtime"],
        [root.quiet, "do_not_disturb_on"],
        [root.quiet && SettingsState.v("dndAlarms"), "alarm"],
        [root.quiet && SettingsState.v("dndUrgent"), "priority_high"]
    ].filter(s => s[0]).map(s => s[1])

    part: "notifications"
    plain: true
    present: !root.quiet || !root.focused
    leaves: Qt.point(root.island ? 0 : 1, -1)
    opened: Qt.rect(root.island ? (root.map.across - root.wide) / 2 : root.map.across - root.wide - root.map.gap, root.island ? 0 : root.map.gap, root.wide, root.most * (root.each + root.between) - root.between)

    onFocusedChanged: drain.play()
    onMostChanged: drain.play()

    Connections {
        target: SettingsState

        function onChangesChanged(): void {
            if (SettingsState.changes[0]?.k === "notifTimeout")
                drain.play();
        }
    }

    FrameAnimation {
        id: drain

        property real left: 1

        function play(): void {
            drain.left = 1;
            if (root.focused && !Appearance.still)
                drain.restart();
        }

        onTriggered: {
            drain.left -= drain.frameTime / Math.max(1, SettingsState.v("notifTimeout"));
            if (drain.left > 0 && root.focused)
                return;
            drain.stop();
            drain.left = 1;
        }
    }

    SquircleRect {
        visible: root.focal > 0.5 && root.island
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.width + root.map.gap * 2
        height: Math.max(root.map.down * SettingsState.v("islandList") / 100, root.height + root.map.gap * 2 + 24)
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: root.radius
        bottomRightRadius: root.radius
        color: SettingsLook.pane
    }

    SquircleRect {
        id: isle

        visible: root.islandShown
        x: Math.min((root.map.across - width) / 2, root.map.across - root.wide - root.map.gap * 2 - width) - root.x
        y: -root.y
        width: SettingsState.v("islandWidth") * root.map.zoom
        height: root.map.down * SettingsState.v("islandList") / 100
        topLeftRadius: 0
        topRightRadius: 0
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 2
    }

    Repeater {
        model: Math.max(1, Math.round(root.most * (root.focal > 0.05 ? 1 : 0)))

        delegate: SquircleRect {
            id: card

            required property int index

            readonly property bool first: card.index === 0
            readonly property bool roomy: card.height >= 40
            readonly property bool tall: card.height >= 66

            y: card.index * (root.each + root.between) * root.focal
            width: root.width
            height: card.first ? root.height + (root.each - root.height) * root.focal : root.each
            opacity: card.first ? 1 : root.focal
            topLeftRadius: root.island && card.first ? 0 : root.radius * (card.first ? root.focal : 1)
            topRightRadius: card.first && root.island ? 0 : card.first ? root.map.corner + (root.radius - root.map.corner) * root.focal : root.radius
            bottomLeftRadius: root.radius
            bottomRightRadius: card.first && !root.island ? root.radius * root.focal : root.radius
            color: root.skin
            stroke: root.outline
            strokeWidth: root.outlineWidth

            MapLabel {
                x: root.map.gap + ((card.width - full) / 2 - root.map.gap) * (1 - root.focal)
                y: root.focal > 0 && card.roomy ? (card.height - height) / 2 + (root.map.gap - (card.height - height) / 2) * root.focal : (card.height - height) / 2
                visible: card.first
                part: "notifications"
                named: root.map.named && (root.focal < 0.5 || card.tall || root.signs.length === 0)
                ink: root.ink
            }

            Row {
                x: card.tall ? root.map.gap : root.map.gap + 34
                y: card.tall ? card.height - height - root.map.gap * 1.2 : (card.height - height) / 2
                visible: card.first && root.focal > 0.5
                spacing: 8

                Repeater {
                    model: root.signs

                    delegate: Icon {
                        required property string modelData

                        name: modelData
                        fill: 1
                        size: 20
                        color: root.ink
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: root.map.gap
                y: card.roomy ? root.map.gap : (card.height - height) / 2
                visible: card.first && root.focal > 0.5
                spacing: 8

                Icon {
                    visible: !root.heard
                    name: "volume_off"
                    fill: 1
                    size: 22
                    color: root.ink
                }

                SoundWave {
                    visible: root.heard
                    width: 56
                    height: 22
                    sound: SettingsState.v("alertSet")
                    loud: SettingsState.v("alertVol")
                    ink: root.ink
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${SettingsState.v("notifTimeout")} s`
                    font.weight: Font.Bold
                    color: root.ink
                }
            }

            SquircleRect {
                id: face

                x: root.map.gap
                anchors.verticalCenter: parent.verticalCenter
                visible: !card.first && root.focal > 0.2
                width: Math.min(card.height * 0.5, root.map.unit * 8)
                height: width
                radius: width * 0.3
                color: root.faint
            }

            Column {
                x: card.first ? root.map.gap : face.x + face.width + root.map.gap
                y: card.first ? card.height - height - root.map.gap * 1.6 : (card.height - height) / 2
                visible: root.focal > 0.5 && (!card.first || card.height > 90 && root.signs.length === 0)
                spacing: Math.max(3, root.map.unit * 1.4)

                MapBar {
                    map: root.map
                    width: (card.width - parent.x - root.map.gap) * [0.8, 0.5, 0.7, 0.6][card.index % 4]
                    color: root.faint
                }

                MapBar {
                    map: root.map
                    visible: card.height > root.map.unit * 11
                    width: (card.width - parent.x - root.map.gap) * [0.55, 0.85, 0.4, 0.75][card.index % 4]
                    color: root.faint
                }
            }

            MapBar {
                map: root.map
                x: root.radius
                y: card.height - height - 3
                visible: root.focal > 0.5 && !root.quiet
                height: Math.max(3, root.map.unit * 0.9)
                width: (card.width - root.radius * 2) * drain.left
                color: root.ink
            }
        }
    }

    Row {
        id: noticeRow

        readonly property real each: Math.min(20, ((root.island ? root.width : isle.width) - root.map.gap * 2) / Math.max(1, root.notices.length * 1.6))

        x: root.island ? root.map.gap : isle.x + (isle.width - width) / 2
        y: root.island ? root.height + root.map.gap : root.map.gap - root.y
        visible: root.focal > 0.5 && (root.island || root.islandShown)
        spacing: Math.min(root.map.gap, noticeRow.each * 0.6)

        Repeater {
            model: root.notices

            delegate: Icon {
                required property string modelData

                name: Catalogue.ROW_BY_KEY[modelData]?.icon ?? ""
                fill: 1
                size: Math.floor(noticeRow.each)
                color: root.ink
            }
        }
    }

    Item {
        id: night

        readonly property bool asked: ["nightFrom", "nightTo", "dndNightly"].indexOf(root.map.recent) >= 0

        readonly property real clear: root.island ? root.opened.x - root.map.gap : root.islandShown ? isle.x + root.x : root.opened.x

        x: root.map.gap - root.x
        y: root.map.down - height - root.map.gap - root.y
        width: Math.min(night.clear - root.map.gap * 2, 460)
        height: 36
        visible: opacity > 0
        opacity: shown.value

        Follow {
            id: shown

            target: root.focal > 0.5 && (night.asked || SettingsState.v("dndNightly")) ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        SquircleRect {
            anchors.fill: parent
            radius: root.radius
            color: SettingsLook.pane
            stroke: SettingsLook.line
            strokeWidth: 1
        }

        Item {
            id: line

            x: 12
            width: parent.width - 24
            height: parent.height

            MapBar {
                map: root.map
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                color: root.faint
            }

            Repeater {
                model: Night.pieces(SettingsState.v("nightFrom"), SettingsState.v("nightTo"))

                delegate: SquircleRect {
                    required property var modelData

                    x: modelData.at * line.width
                    anchors.verticalCenter: parent.verticalCenter
                    width: modelData.width * line.width
                    height: 14
                    pill: "place"
                    color: SettingsState.v("dndNightly") ? Appearance.colour.text : root.faint

                    Icon {
                        anchors.centerIn: parent
                        visible: parent.width > 30
                        name: "bedtime"
                        fill: 1
                        size: 12
                        color: SettingsLook.inkOn(Appearance.colour.text)
                    }
                }
            }
        }
    }
}
