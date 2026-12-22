pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue
import "../places.js" as Places

Item {
    id: root

    required property ScreenMap map

    property string shown: ""

    readonly property string wanted: root.map.alone && !Places.PLACE_BY_ID[root.map.subject]?.part ? root.map.subject : ""
    readonly property var place: Places.PLACE_BY_ID[root.shown] ?? null
    readonly property var face: PlaceFaces.faces[root.shown] ?? ({})
    readonly property color hue: SettingsLook.hueOf(root.shown)
    readonly property color ink: SettingsLook.inkOn(root.hue)
    readonly property bool on: !root.face.toggle || root.face.toggle.on
    readonly property real pad: Math.max(14, root.map.unit * 5)
    readonly property bool roomy: root.map.named && root.map.down > 230

    readonly property var facts: {
        const rows = (root.place?.rows ?? []).concat(root.map.openRows);
        const out = [];
        for (const row of rows) {
            if (!row?.k || !["toggle", "seg", "step", "choice", "slider"].includes(row.kind) || !Catalogue.present(row, SettingsState) || !Catalogue.present(row.group, SettingsState))
                continue;
            const v = SettingsState.v(row.k);
            if (v === undefined || v === null)
                continue;
            const loud = row.k === root.map.recent;
            const toggle = row.kind === "toggle";
            const label = Catalogue.sentence(Catalogue.labelOf(row));
            const value = Catalogue.sentence(String(Catalogue.val(row.held, SettingsState) ?? Catalogue.show(row, v, SettingsState) ?? ""));
            if (row.k === root.face.slider?.key || !toggle && !value)
                continue;
            out.push({
                icon: row.icon ?? "tune",
                text: toggle ? label : `${label}: ${value}`,
                on: !toggle || !!v,
                loud
            });
        }
        return out;
    }

    onWantedChanged: if (root.wanted)
        root.shown = root.wanted

    Component.onCompleted: root.shown = root.wanted

    visible: here.value > 0
    opacity: here.value

    Follow {
        id: here

        target: root.wanted ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    SquircleRect {
        id: card

        anchors.centerIn: parent
        width: root.map.across * 0.84
        height: Math.min(card.tallest, flow.start + (root.facts.length ? flow.height : -root.pad * 0.7) + root.pad)
        scale: 0.94 + 0.06 * here.value
        radius: Math.max(12, root.map.unit * 5)
        color: Appearance.blend(root.map.empty, root.hue, lit.value)
        stroke: root.hue
        strokeWidth: root.on ? 0 : 2

        readonly property real tallest: root.map.down * 0.84
        readonly property color own: root.on ? root.ink : Appearance.colour.text

        Follow {
            id: lit

            target: root.on ? 1 : 0.14
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        Row {
            id: head

            x: root.pad
            y: root.pad
            spacing: Appearance.padding.normal

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: root.place?.icon ?? ""
                fill: 1
                size: Math.max(26, root.map.unit * 11)
                color: card.own
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    Accessible.ignored: true
                    text: root.place?.name ?? ""
                    font.pixelSize: root.roomy ? Appearance.font.size.large : Appearance.font.size.normal
                    font.weight: Font.Bold
                    color: card.own
                }

                StyledText {
                    Accessible.ignored: true
                    visible: text !== ""
                    width: Math.min(implicitWidth, card.width - head.x - parent.x - root.pad)
                    text: root.face.status ?? ""
                    elide: Text.ElideRight
                    color: card.own
                }
            }
        }

        Row {
            id: meter

            readonly property var slider: root.face.slider ?? null
            readonly property real level: meter.slider ? (meter.slider.value - meter.slider.from) / Math.max(0.001, meter.slider.to - meter.slider.from) : 0
            readonly property int bars: 24

            x: root.pad
            y: head.y + head.height + root.pad * 0.7
            visible: !!meter.slider
            height: meter.visible ? Math.max(16, card.tallest * 0.22) : 0
            spacing: Math.max(2, root.map.unit * 0.9)

            Repeater {
                model: meter.bars

                delegate: SquircleRect {
                    required property int index

                    width: (card.width - root.pad * 2 - (meter.bars - 1) * meter.spacing) / meter.bars
                    height: meter.height * (0.3 + 0.7 * (index + 1) / meter.bars)
                    y: meter.height - height
                    radius: width * 0.3
                    color: Qt.alpha(card.own, root.face.still ? 0.2 : Math.max(0.2, Math.min(1, meter.level * meter.bars - index)))
                }
            }
        }

        Flow {
            id: flow

            readonly property real start: meter.visible ? meter.y + meter.height + root.pad * 0.7 : head.y + head.height + root.pad * 0.7
            readonly property int lines: Math.max(0, Math.floor((card.tallest - flow.start - root.pad + flow.spacing) / (40 + flow.spacing)))
            readonly property int most: flow.lines * Math.max(1, Math.floor(flow.width / 250))
            readonly property int from: Math.max(0, Math.min(root.facts.findIndex(f => f.loud) - flow.most + 1, root.facts.length - flow.most))

            x: root.pad
            y: flow.start
            width: card.width - root.pad * 2
            spacing: 8

            Repeater {
                model: root.facts.slice(flow.from, flow.from + flow.most)

                delegate: MapFact {
                    required property var modelData

                    icon: modelData.icon
                    text: modelData.text
                    on: modelData.on
                    loud: modelData.loud
                    ink: card.own
                    hue: root.on ? root.hue : Appearance.colour.surfaceSolid
                    room: flow.width
                }
            }
        }
    }
}
