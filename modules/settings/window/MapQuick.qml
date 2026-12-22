pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings
import qs.services
import "../../../services/quick-set.js" as Quick

MapBlock {
    id: root

    readonly property bool arc: SettingsState.v("arcEdge")
    readonly property real size: SettingsState.v("arcSize")
    readonly property real reach: root.map.unit * (15 + (18 * root.size - 15) * root.focal)
    readonly property real band: Math.max(12, root.map.unit * (6 + (9 * root.size - 6) * root.focal))

    readonly property var order: SettingsState.v("quickOrder").split(" ")
    readonly property var hidden: SettingsState.v("quickHidden").split(" ")
    readonly property var shown: Quick.shown(root.order, root.hidden, QuickSet.missing)
    readonly property bool everything: root.shown.tiles.concat(root.shown.switches, root.shown.levels).every(key => root.hidden.includes(key))
    readonly property var wedges: {
        const off = root.everything ? [] : root.hidden;
        const here = key => !QuickSet.missing.includes(key);
        const rest = ["power", "dark", "awake", "record", "vpn"].some(key => here(key) && !off.includes(key));
        const list = Quick.arrange(["network", "bluetooth", "sound", "quiet"].filter(here).map(key => ({
                        key
                    })), root.order, off).map(item => item.key);
        return rest || !list.length ? list.concat("more") : list;
    }
    readonly property var icons: ({
            network: "wifi",
            bluetooth: "bluetooth",
            sound: "volume_up",
            power: "speed",
            quiet: "do_not_disturb_on",
            awake: "coffee",
            microphone: "mic",
            dark: "dark_mode",
            record: "screen_record",
            vpn: "vpn_lock",
            volume: "volume_up",
            brightness: "brightness_6",
            nightlight: "nightlight",
            more: "more_horiz"
        })

    readonly property real space: root.map.unit * 2
    readonly property real breadth: root.map.unit * 56
    readonly property real inner: root.breadth - root.space * 5
    readonly property var sizes: ({
            tiles: root.map.unit * 11,
            switches: root.map.unit * 8,
            levels: root.map.unit * 6
        })
    readonly property var stack: {
        const names = SettingsState.v("quickSliders") === "top" ? ["levels", "tiles", "switches"] : ["tiles", "switches", "levels"];
        const made = Quick.stack(names.map(g => Quick.tall(root.shown[g].length, g === "levels" ? 1 : 2, root.sizes[g], root.space)), root.space * 2);
        return {
            tops: Quick.each(g => made.tops[names.indexOf(g)]),
            total: made.total
        };
    }
    readonly property var slots: Quick.each(g => Quick.slots(root.shown[g], g === "levels" ? 1 : 2, root.inner, root.sizes[g], root.space, root.space))

    part: "quick"
    plain: root.arc
    leaves: Qt.point(1, 0)
    topRight: 0
    bottomRight: 0
    radius: Math.max(6, root.map.unit * (2 + 2 * root.focal))
    opened: {
        if (!root.arc) {
            const h = root.stack.total + root.space * 5;
            return Qt.rect(root.map.across - root.breadth, (root.map.down - h) / 2, root.breadth, h);
        }
        const reach = root.map.unit * 18 * root.size;
        const band = root.map.unit * 9 * root.size;
        const h = reach * 2 + band;
        const w = reach + band / 2;
        return Qt.rect(root.map.across - w, (root.map.down - h) / 2, w, h);
    }

    component Arcs: Shape {
        id: arcs

        property color tone: SettingsLook.pane
        property real reach: root.reach
        property real thick: root.band

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: arcs.tone
            strokeWidth: arcs.thick
            capStyle: ShapePath.FlatCap

            PathAngleArc {
                centerX: root.width
                centerY: root.height / 2
                radiusX: arcs.reach
                radiusY: arcs.reach
                startAngle: 90
                sweepAngle: 180
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.arc
        sourceComponent: Item {
            Arcs {}

            Repeater {
                model: root.wedges

                delegate: Icon {
                    required property string modelData
                    required property int index

                    readonly property real turn: Math.PI * (0.5 + (index + 0.5) / root.wedges.length)

                    x: root.width + Math.cos(turn) * root.reach - width / 2
                    y: root.height / 2 - Math.sin(turn) * root.reach - height / 2
                    visible: opacity > 0
                    opacity: root.focal * 2 - 1
                    name: root.icons[modelData]
                    fill: 1
                    size: root.band * 0.5
                    color: root.ink
                }
            }

            SquircleRect {
                anchors.verticalCenter: parent.verticalCenter
                width: tag.full + root.map.gap * 2
                height: Math.max(30, root.map.unit * 8)
                visible: root.map.named && opacity > 0
                opacity: 1 - root.focal * 2
                radius: height * 0.3
                color: root.skin
                stroke: root.outline
                strokeWidth: root.outlineWidth

                MapLabel {
                    id: tag

                    anchors.centerIn: parent
                    part: "quick"
                    named: root.map.named
                    ink: root.ink
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                x: root.width - width - 2
                visible: !root.map.named || root.focal > 0.5
                name: root.focal < 0.5 ? root.place.icon : SettingsState.v("arcSounds") ? "music_note" : "music_off"
                fill: 1
                size: Math.min(root.focal > 0.5 ? 40 : 22, root.reach - root.band / 2 - 2)
                color: root.ink
            }
        }
    }

    Column {
        id: sign

        anchors.centerIn: parent
        visible: !root.arc && opacity > 0
        opacity: 1 - root.focal * 2
        spacing: root.map.gap

        MapLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            part: "quick"
            named: root.map.named
            ink: root.ink
        }

        Repeater {
            model: root.map.named ? [0.55, 0.75] : []

            delegate: SquircleRect {
                id: bar

                required property real modelData

                width: root.width - root.map.gap * 2
                height: Math.max(6, root.map.unit * 3)
                pill: "object"
                color: root.faint

                SquircleRect {
                    width: parent.width * bar.modelData
                    height: parent.height
                    pill: "object"
                    color: root.faint
                }
            }
        }
    }

    Item {
        x: root.space * 2.5
        y: root.space * 2.5
        visible: !root.arc && opacity > 0
        opacity: root.focal * 2 - 1

        Repeater {
            model: Quick.KEYS

            delegate: SquircleRect {
                id: control

                required property string modelData

                readonly property string group: Quick.groupOf(modelData)
                readonly property var slot: root.slots[group][modelData] ?? null
                readonly property bool level: group === "levels"

                x: goesX.value * root.map.unit
                y: goesY.value * root.map.unit
                width: slot?.width ?? 0
                height: root.sizes[group]
                visible: !!slot
                pill: "object"
                color: control.group === "switches" ? "transparent" : root.faint

                Follow {
                    id: goesX

                    target: (control.slot?.x ?? 0) / root.map.unit
                    speed: Appearance.animation.revealSpeed
                    epsilon: 0.02
                    startsAtTarget: true
                }

                Follow {
                    id: goesY

                    target: (root.stack.tops[control.group] + (control.slot?.y ?? 0)) / root.map.unit
                    speed: Appearance.animation.revealSpeed
                    epsilon: 0.02
                    startsAtTarget: true
                }

                SquircleRect {
                    visible: control.level
                    width: control.height + (control.width - control.height) * ({
                            volume: 0.55,
                            brightness: 0.75
                        }[control.modelData] ?? 0.35)
                    height: control.height
                    pill: "object"
                    color: root.ink
                }

                SquircleRect {
                    id: dot

                    x: control.level ? 0 : (control.height - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: control.level ? control.height : Math.min(control.height * 0.76, root.map.unit * 7)
                    height: width
                    pill: "object"
                    color: control.level ? "transparent" : root.ink

                    Icon {
                        anchors.centerIn: parent
                        name: root.icons[control.modelData]
                        fill: 1
                        size: parent.width * 0.62
                        color: SettingsLook.inkOn(root.ink)
                    }
                }

                SquircleRect {
                    visible: !control.level
                    x: dot.x + dot.width + root.space
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(root.map.unit * 10, control.width - x - root.space)
                    height: Math.max(3, root.map.unit * 1.2)
                    pill: "object"
                    color: root.faint
                }
            }
        }
    }

    SquircleRect {
        readonly property real grown: SettingsState.v("quickEdgeLength")

        visible: root.focal > 0.02 && (root.arc || SettingsState.v("quickEdge"))
        opacity: root.focal
        x: root.width - width
        y: (root.height - height) / 2
        width: Math.max(3, root.map.unit * 1.1)
        height: root.map.down * grown
        pill: "object"
        color: root.ink
    }

    MapFact {
        id: stay

        visible: opacity > 0
        opacity: !root.arc && root.map.recent === "quickLinger" ? root.focal : 0
        x: -width - root.map.gap
        y: (root.height - height) / 2
        icon: SettingsState.v("quickLinger") > 0 ? "timer" : "timer_off"
        text: SettingsState.v("quickLinger") > 0 ? `${(SettingsState.v("quickLinger") / 1000).toFixed(1)} s` : ""
        ink: root.ink
        hue: SettingsLook.pane
        room: root.map.across - root.width - root.map.gap * 3
    }
}
