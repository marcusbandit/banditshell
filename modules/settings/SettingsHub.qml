pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "catalogue.js" as Catalogue

Column {
    id: root

    property var cat: SettingsView.cat
    readonly property var s: SettingsState
    readonly property var suggestion: root.cat ? root.cat.suggest(root.s) : null
    readonly property var note: root.suggestion && !(root.suggestion.set && root.tiles.some(t => t.k === root.suggestion.set[0])) ? root.suggestion : null
    readonly property var notice: root.cat?.notice ? root.cat.notice(root.s) : null
    readonly property var tiles: (root.cat?.tiles ?? []).filter(t => Catalogue.present(t, SettingsState))
    readonly property int columns: SettingsView.tiny ? 2 : Math.max(2, Math.min(root.tiles.length, Math.floor(root.width / 180)))

    function tileOn(k: string): bool {
        return !!root.s.v(k);
    }

    function flip(t: var): void {
        const on = root.tileOn(t.k);
        if (t.k === "warm")
            SettingsState.set("warmth", on ? 0 : 45);
        else
            SettingsState.set(t.k, !on);
    }

    function follow(note: var): void {
        if (note.go)
            return SettingsView.go(note.go);
        SettingsState.set(note.set[0], note.set[1]);
        SettingsView.drop(`${note.label.toLowerCase()} · done`, note.icon);
    }

    width: parent ? parent.width : 0
    spacing: 0

    SettingsCell {
        width: root.width
        row: root.notice ?? {
            kind: "fact",
            text: ""
        }
    }

    Item {
        width: 1
        height: root.notice ? Appearance.padding.card : 0
    }

    SettingsRowFrame {
        width: root.width
        visible: !!root.note
        notice: true
        icon: root.note?.icon ?? ""
        label: root.note?.label ?? ""
        detail: root.note?.detail ?? ""
        onActivated: root.follow(root.note)

        Button {
            visible: !!root.note?.set
            anchors.verticalCenter: parent.verticalCenter
            size: 0
            style: "accent"
            text: "Do it"
            onClicked: root.follow(root.note)
        }

        Icon {
            visible: !root.note?.set
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron_right"
            color: Appearance.colour.text
        }
    }

    Item {
        width: 1
        height: root.note ? Appearance.padding.card : 0
    }

    Flow {
        id: grid

        width: root.width
        spacing: Appearance.padding.hair

        readonly property real cell: Math.floor((width - (root.columns - 1) * spacing) / root.columns)

        Repeater {
            model: root.tiles

            delegate: Item {
                id: tile

                Accessible.role: Accessible.CheckBox
                Accessible.name: tile.modelData.label
                Accessible.description: tile.det
                Accessible.checkable: true
                Accessible.checked: tile.on
                Accessible.onPressAction: tile.press()
                Accessible.onToggleAction: tile.press()

                function press(): void {
                    if (!tile.off)
                        root.flip(tile.modelData);
                }

                required property var modelData
                required property int index

                readonly property bool lead: tile.index === 0 && root.columns === 2 && root.tiles.length % 2 === 1
                readonly property bool on: root.tileOn(tile.modelData.k)
                readonly property bool off: !!tile.modelData.dis && tile.modelData.dis(root.s)
                readonly property string det: tile.modelData.det ? String(tile.modelData.det(root.s)) : tile.on ? "on" : "off"

                width: tile.lead ? grid.width : grid.cell
                height: Appearance.padding.card * 2 + Appearance.icon.large + Appearance.padding.small + Appearance.font.line.small * 2 + 4
                readonly property bool explains: tile.off && !!tile.modelData.explains

                opacity: tile.off && !tile.explains ? Appearance.opacity.disabled : 1
                scale: squeeze.value

                Follow {
                    id: squeeze

                    target: press.pressed && !tile.off ? 0.96 : 1
                    speed: Appearance.animation.revealSpeed
                    epsilon: Appearance.animation.fadeEpsilon
                    startsAtTarget: true
                }

                FollowColour {
                    id: tileTone

                    target: press.pressed && !tile.on && !tile.off ? Appearance.colour.fillStronger : tileHover.hovered && !tile.on && !tile.off ? Appearance.colour.fillStrong : Appearance.colour.fill
                    speed: Appearance.animation.revealSpeed
                }

                Spring {
                    id: shape

                    target: tile.on ? 1 : 0
                    stiffness: 260
                    damping: 20
                    epsilon: 0.002
                    Component.onCompleted: snap()
                }

                readonly property real round: Appearance.rounding.normal + (Math.min(tile.height / 2, Appearance.rounding.large * 1.6) - Appearance.rounding.normal) * shape.value

                SquircleRect {
                    anchors.fill: parent
                    radius: tile.round
                    color: tileTone.value

                    SquircleRect {
                        anchors.fill: parent
                        radius: tile.round
                        color: Appearance.colour.chosen
                        opacity: Math.max(0, Math.min(1, shape.value))
                        visible: opacity > 0.01
                    }
                }

                Column {
                    x: Appearance.padding.card
                    y: Appearance.padding.card
                    width: parent.width - Appearance.padding.card * 2
                    spacing: 2

                    Icon {
                        name: tile.modelData.icon
                        size: Appearance.icon.large
                        fill: tile.on ? 1 : 0
                        color: tile.on ? Appearance.colour.onChosen : tile.explains ? Appearance.colour.textGhost : Appearance.colour.textFaint
                    }

                    Item {
                        width: 1
                        height: Appearance.padding.small - 2
                    }

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        text: tile.modelData.label
                        elide: Text.ElideRight
                        color: tile.on ? Appearance.colour.onChosen : tileHover.hovered ? Appearance.colour.text : Appearance.colour.textDim
                    }

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        text: tile.det
                        elide: Text.ElideRight
                        color: tile.on ? Qt.alpha(Appearance.colour.onChosen, 0.7) : tile.explains ? Appearance.colour.text : Appearance.colour.textFaint
                    }
                }

                HoverHandler {
                    id: tileHover
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    enabled: !tile.off
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tile.press()
                }
            }
        }
    }

    Item {
        width: 1
        height: Appearance.padding.large
    }

    Column {
        width: root.width
        spacing: Appearance.stroke.line

        Repeater {
            id: pages

            model: (root.cat?.pages ?? []).filter(p => Catalogue.present(p, SettingsState))

            delegate: SettingsRowFrame {
                id: page

                required property var modelData
                required property int index

                joinedAbove: page.index > 0
                joinedBelow: page.index < pages.count - 1
                looseAbove: page.index > 0 && (pages.itemAt(page.index - 1)?.loose ?? false)
                looseBelow: page.index < pages.count - 1 && (pages.itemAt(page.index + 1)?.loose ?? false)
                readonly property bool closed: !!page.modelData.closed && page.modelData.closed(root.s)

                width: root.width
                card: true
                icon: page.modelData.icon
                iconColour: page.closed || !Appearance.huedAtRest && !page.hot ? Appearance.colour.textDim : Appearance.hueFor(page.modelData.id, Appearance.colour.textDim)
                label: Catalogue.nameOf(page.modelData, SettingsState)
                detail: String(page.modelData.status(root.s) ?? "")
                off: false
                interactive: !page.closed
                onActivated: SettingsView.go(page.modelData.id)

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !page.closed
                    name: "chevron_right"
                    color: Appearance.colour.textFaint
                }
            }
        }
    }
}
