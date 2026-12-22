pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

StagePart {
    id: root

    readonly property var launcher: Config.values.launcher
    readonly property bool alphabet: root.launcher.concept === "alphabet"
    readonly property var rows: {
        if (root.alphabet)
            return root.stage.apps.slice().sort((a, b) => a.name.localeCompare(b.name)).slice(0, 6);
        const pinned = root.launcher.list.pinned ? Apps.starredApps.slice(0, 3) : [];
        const recent = root.launcher.list.recents ? Apps.recent(3, pinned) : [];
        const out = pinned.concat(recent);
        return out.length || !root.launcher.list.pinned && !root.launcher.list.recents ? out : root.stage.apps.slice(0, 3);
    }
    readonly property real rowHeight: Math.max(Appearance.sizes.rowHeight, Appearance.sizes.launcherIcon + Appearance.padding.small * 2)
    readonly property real barHeight: Appearance.font.size.normal + Appearance.padding.large * 1.4

    part: "launcher"
    width: Math.min(Appearance.sizes.launcherWidth, root.stage.width * 0.6)
    height: grown.value
    x: (root.stage.width - width) / 2
    y: root.alphabet ? (root.stage.height - height) / 2 : Math.max(root.stage.inset + 8, Math.min(root.stage.height * root.launcher.list.searchAt - root.barHeight / 2, root.stage.height - height - root.stage.inset - 8))

    Follow {
        id: grown

        target: root.alphabet ? root.stage.height * 0.7 : body.height + Appearance.padding.normal * 2
        speed: Appearance.animation.revealSpeed
        epsilon: 0.5
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.large
        color: Appearance.colour.surface
        rim: 1
    }

    Column {
        id: body

        x: Appearance.padding.normal
        y: Appearance.padding.normal
        width: root.width - Appearance.padding.normal * 2 - (root.alphabet ? 40 : 0)
        spacing: Appearance.padding.hair

        SquircleRect {
            width: parent.width
            height: root.barHeight
            radius: Appearance.rounding.normal
            color: Appearance.colour.fillStrong
            visible: !root.alphabet

            Icon {
                id: glass

                x: Appearance.padding.card
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                size: Appearance.icon.large
                color: Appearance.colour.textDim
            }

            SquircleRect {
                x: glass.x + glass.width + Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Appearance.font.size.normal
                color: Appearance.colour.text
            }
        }

        Repeater {
            model: root.rows

            delegate: SquircleRect {
                id: line

                required property var modelData
                required property int index

                readonly property bool on: line.index === 0

                width: parent.width
                height: root.rowHeight
                radius: Appearance.rounding.normal
                color: line.on ? Appearance.colour.chosen : "transparent"

                StageText {
                    id: letter

                    x: Appearance.padding.card
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.alphabet
                    width: root.alphabet ? 28 : 0
                    text: line.modelData.name.charAt(0).toUpperCase()
                    color: line.on ? Appearance.colour.onChosen : Appearance.colour.textFaint
                }

                AppMark {
                    id: mark

                    x: letter.x + letter.width
                    anchors.verticalCenter: parent.verticalCenter
                    size: Appearance.sizes.launcherIcon
                    spec: AppIcons.markFor(line.modelData.id, "colour")
                    color: line.on ? Appearance.colour.onChosen : Appearance.colour.textDim
                }

                StageText {
                    x: mark.x + mark.size + Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData.name
                    color: line.on ? Appearance.colour.onChosen : Appearance.colour.text
                }
            }
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: Appearance.padding.card
        anchors.verticalCenter: parent.verticalCenter
        visible: root.alphabet

        Repeater {
            model: root.alphabet ? 13 : 0

            delegate: StageText {
                required property int index

                text: String.fromCharCode(65 + index * 2)
                color: index === 2 ? Appearance.colour.text : Appearance.colour.textFaint
                lineHeight: root.height * 0.9 / 13
            }
        }
    }
}
