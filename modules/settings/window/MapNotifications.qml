pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

MapBlock {
    id: root

    readonly property bool island: SettingsState.v("notifPlace") === "island"
    readonly property bool quiet: SettingsState.v("dnd")
    readonly property int most: SettingsState.v("notifPopups")
    readonly property real wide: root.island ? SettingsState.v("islandWidth") * root.map.zoom * 1.25 : root.map.across * 0.42
    readonly property real each: Math.min(root.map.unit * 17, (root.map.down - root.map.gap * 2) / root.most - root.between)
    readonly property real between: Math.max(3, root.map.unit * 1.5)
    readonly property bool islandShown: root.focal > 0.5 && !root.island && root.map.openRows.some(r => r.k === "islandWidth")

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
        color: Appearance.blend(root.map.empty, root.hue, 0.22)
    }

    SquircleRect {
        visible: root.islandShown
        x: (root.map.across - width) / 2 - root.x
        y: -root.y
        width: Math.min(SettingsState.v("islandWidth") * root.map.zoom, root.map.across - root.wide * 2 - root.map.gap * 4)
        height: root.map.down * SettingsState.v("islandList") / 100
        topLeftRadius: 0
        topRightRadius: 0
        color: Appearance.blend(root.map.empty, root.hue, 0.22)
        stroke: root.hue
        strokeWidth: 2
    }

    Repeater {
        model: Math.max(1, Math.round(root.most * (root.focal > 0.05 ? 1 : 0)))

        delegate: SquircleRect {
            id: card

            required property int index

            readonly property bool first: card.index === 0
            readonly property bool roomy: card.height >= 40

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
                named: root.map.named
                ink: root.ink
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: root.map.gap
                y: card.roomy ? root.map.gap : (card.height - height) / 2
                visible: card.first && root.focal > 0.5
                spacing: 8

                Icon {
                    visible: SettingsState.v("dndNightly")
                    name: "bedtime"
                    fill: 1
                    size: 22
                    color: root.ink
                }

                Icon {
                    visible: root.quiet
                    name: "do_not_disturb_on"
                    fill: 1
                    size: 22
                    color: root.ink
                }

                Icon {
                    name: !SettingsState.v("alerts") || SettingsState.v("alertVol") <= 0 ? "volume_off" : SettingsState.v("alertVol") < 0.5 ? "volume_down" : "volume_up"
                    fill: 1
                    size: 22
                    color: root.ink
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
                visible: root.focal > 0.5 && (!card.first || card.height > 90)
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
        x: root.island ? root.map.gap : (root.map.across - root.wide - root.map.gap) / 2 - root.x - width / 2
        y: root.island ? root.height + root.map.gap : root.map.gap - root.y
        visible: root.focal > 0.5 && (root.island || root.islandShown)
        spacing: root.map.gap

        Repeater {
            model: [["islandMusic", "music_note"], ["islandDownloads", "download"]].filter(i => SettingsState.v(i[0]))

            delegate: Icon {
                required property var modelData

                name: modelData[1]
                fill: 1
                size: 24
                color: root.hue
            }
        }
    }
}
