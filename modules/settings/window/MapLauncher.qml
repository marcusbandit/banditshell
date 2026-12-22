pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

MapBlock {
    id: root

    readonly property bool letters: SettingsState.v("concept") === "alphabet"
    readonly property real at: root.letters ? 0 : SettingsState.v("searchAt")
    readonly property real zoom: root.map.zoom + (0.42 * root.map.unit / 5 - root.map.zoom) * (1 - root.focal)
    readonly property real icon: Math.max(8, SettingsState.v("launcherIcon") * root.zoom)
    readonly property real pitch: root.icon + Math.max(5, root.map.unit * 2.2)
    readonly property real above: Math.max(0, field.y - root.map.gap)
    readonly property real below: Math.max(0, root.height - field.y - field.height - root.map.gap * 2)
    readonly property int upper: Math.floor(root.above / root.pitch)
    readonly property int lower: Math.floor(root.below / root.pitch)
    readonly property int most: root.upper + root.lower
    readonly property bool roomy: root.focal > 0.5 && root.map.named

    readonly property var results: {
        const found = [];
        const said = r => ({
                    icon: r.icon ?? "tune",
                    text: Catalogue.sentence(Catalogue.labelOf(r)),
                    value: r.kind === "toggle" ? "" : Catalogue.sentence(Catalogue.show(r, SettingsState.v(r.k), SettingsState)),
                    on: r.kind !== "toggle" || !!SettingsState.v(r.k),
                    toggle: r.kind === "toggle",
                    key: r.k
                });
        if (root.focused) {
            const rows = root.map.openRows.filter(r => r.k && ["toggle", "seg", "step", "choice", "slider"].includes(r.kind));
            const last = rows.findIndex(r => r.k === root.map.recent);
            const from = Math.max(0, Math.min(last - Math.floor(root.most / 2), rows.length - root.most));
            found.push(...rows.slice(from, from + root.most).map(said));
        }
        const fill = [];
        if (SettingsState.v("listPinned"))
            fill.push(["keep", 0.6], ["keep", 0.45]);
        if (SettingsState.v("listRecents"))
            fill.push(["history", 0.7], ["history", 0.5]);
        fill.push(["", 0.65], ["", 0.4], ["", 0.55], ["", 0.7], ["", 0.45], ["", 0.6], ["", 0.5], ["", 0.4]);
        for (const f of fill)
            found.push({
                icon: f[0],
                bar: f[1]
            });
        return found.slice(0, root.most);
    }

    part: "launcher"
    bottomLeft: root.radius * (1 - root.focal)
    bottomRight: root.radius * (1 - root.focal)
    opened: {
        const w = Math.min(root.map.across, SettingsState.v("launcherW") * root.map.zoom);
        const h = root.map.down * 0.8;
        return Qt.rect((root.map.across - w) / 2, root.map.down - h, w, h);
    }

    SquircleRect {
        id: field

        x: root.map.gap
        y: root.map.gap + (root.height - root.map.gap * 2 - height) * root.at
        width: root.width - root.map.gap * 2
        height: root.map.titled
        radius: root.radius * 0.7
        color: root.faint

        MapLabel {
            x: Math.max(6, root.map.gap * 0.7)
            anchors.verticalCenter: parent.verticalCenter
            part: "launcher"
            named: root.map.named
            ink: root.ink
        }
    }

    Repeater {
        model: root.results

        delegate: Item {
            id: line

            required property var modelData
            required property int index

            readonly property bool first: line.index === 0
            readonly property color own: line.first && !line.modelData.text || line.modelData.key === root.map.recent && !!line.modelData.key ? root.ink : root.faint

            x: root.map.gap * 1.5 + (root.letters ? root.map.unit * 6 : 0)
            y: line.index < root.lower ? field.y + field.height + root.map.gap + line.index * root.pitch : field.y - root.map.gap - (line.index - root.lower + 1) * root.pitch + root.pitch - root.icon
            width: root.width - x - root.map.gap * 1.5 - (root.letters ? root.map.unit * 5 : 0)
            height: root.icon

            StyledText {
                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                x: -root.map.unit * 6
                visible: root.letters && line.index % 2 === 0
                text: "ACFMST"[line.index / 2] ?? ""
                font.weight: Font.Bold
                color: root.ink
            }

            SquircleRect {
                id: tile

                width: root.icon
                height: root.icon
                radius: root.icon * 0.3
                color: line.own

                Icon {
                    anchors.centerIn: parent
                    visible: root.icon >= 14 && !!line.modelData.icon
                    name: line.modelData.icon
                    fill: 1
                    size: root.icon * 0.62
                    color: line.own === root.ink ? root.skin : root.ink
                }
            }

            MapBar {
                anchors.verticalCenter: parent.verticalCenter
                x: tile.width + root.map.gap
                visible: !line.modelData.text || !root.roomy
                map: root.map
                width: (line.width - x) * (line.modelData.bar ?? 0.6)
                color: line.own
            }

            StyledText {
                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                visible: root.roomy && !!line.modelData.text
                x: tile.width + root.map.gap
                width: line.width - x - state.width - root.map.gap
                text: line.modelData.text ?? ""
                elide: Text.ElideRight
                font.weight: line.own === root.ink ? Font.Bold : Font.Normal
                color: root.ink
                opacity: line.modelData.on ? 1 : 0.55
            }

            Item {
                id: state

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.roomy && !!line.modelData.text
                width: line.modelData.toggle ? 24 : Math.min(line.width * 0.45, value.implicitWidth)
                height: 24

                Icon {
                    visible: !!line.modelData.toggle
                    name: line.modelData.on ? "check_circle" : "circle"
                    fill: line.modelData.on ? 1 : 0
                    size: 24
                    color: root.ink
                }

                StyledText {
                    id: value

                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !line.modelData.toggle
                    width: parent.width
                    text: line.modelData.value ?? ""
                    elide: Text.ElideRight
                    font.weight: Font.Bold
                    color: root.ink
                }
            }
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: root.map.gap
        y: field.y + field.height + root.map.gap
        visible: root.letters && root.focal > 0.5
        spacing: Math.max(2, root.map.unit * 0.9)

        Repeater {
            model: 14

            delegate: SquircleRect {
                required property int index

                anchors.right: parent.right
                width: root.map.unit * (index === 3 ? 4 : 2)
                height: Math.max(3, root.map.unit * 1.2)
                pill: "place"
                color: index === 3 ? root.ink : root.faint
            }
        }
    }
}
