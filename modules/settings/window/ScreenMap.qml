pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property string subject: ""
    property string pointed: ""

    readonly property bool named: root.width >= SettingsLook.named - 20
    readonly property real foot: Math.round(root.height * 0.075)
    readonly property real bezel: Math.max(6, Math.round(root.height * 0.018))
    readonly property real unit: glass.height / 100
    readonly property color casing: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.34)
    readonly property color ghost: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.2)
    readonly property real gap: Math.max(6, root.unit * 2.6)

    readonly property real titled: Math.max(30, root.unit * 9)

    signal picked(string part)

    component Bar: SquircleRect {
        height: Math.max(4, root.unit * 1.7)
        pill: "place"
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
            color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.24)
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: root.height * 0.42
            height: Math.max(5, root.height * 0.016)
            pill: "object"
            color: root.casing
        }
    }

    SquircleRect {
        id: casing

        width: root.width
        height: root.height - root.foot
        radius: Math.max(14, root.height * 0.035)
        color: root.casing
    }

    Item {
        id: glass

        readonly property real corner: Math.max(8, root.height * 0.02)

        x: root.bezel
        y: root.bezel
        width: casing.width - root.bezel * 2
        height: casing.height - root.bezel * 2

        MapBlock {
            id: wallpaper

            readonly property color sky: Appearance.blend(Appearance.colour.surfaceSolid, wallpaper.skin, 0.2)

            part: "wallpaper"
            map: root
            anchors.fill: parent
            plain: true

            SquircleRect {
                anchors.fill: parent
                radius: glass.corner
                color: wallpaper.sky
            }

            SquircleRect {
                x: glass.width * 0.6
                y: glass.height * 0.5
                width: root.unit * 17
                height: width
                pill: "object"
                color: Appearance.blend(wallpaper.sky, wallpaper.skin, 0.45)
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Appearance.blend(wallpaper.sky, wallpaper.skin, 0.2)
                    strokeColor: "transparent"

                    PathSvg {
                        path: {
                            const w = glass.width;
                            const h = glass.height;
                            const c = glass.corner * 0.75;
                            return `M 0 ${h * 0.72} C ${w * 0.2} ${h * 0.5} ${w * 0.32} ${h * 0.62} ${w * 0.5} ${h * 0.74} S ${w * 0.82} ${h * 0.56} ${w} ${h * 0.7} V ${h - c} Q ${w} ${h} ${w - c} ${h} H ${c} Q 0 ${h} 0 ${h - c} Z`;
                        }
                    }
                }

                ShapePath {
                    fillColor: Appearance.blend(wallpaper.sky, wallpaper.skin, 0.36)
                    strokeColor: "transparent"

                    PathSvg {
                        path: {
                            const w = glass.width;
                            const h = glass.height;
                            const c = glass.corner * 0.75;
                            return `M 0 ${h * 0.92} C ${w * 0.25} ${h * 0.86} ${w * 0.4} ${h * 0.96} ${w * 0.6} ${h * 0.84} S ${w * 0.9} ${h * 0.82} ${w} ${h * 0.88} V ${h - c} Q ${w} ${h} ${w - c} ${h} H ${c} Q 0 ${h} 0 ${h - c} Z`;
                        }
                    }
                }
            }

            SquircleRect {
                x: launcher.x + (launcher.width - width) / 2
                y: glass.height - height - root.gap
                width: paper.width + root.gap * 2
                height: Math.max(30, root.unit * 8)
                radius: height * 0.3
                color: wallpaper.skin
                stroke: wallpaper.hot ? Appearance.colour.text : "transparent"
                strokeWidth: wallpaper.hot ? 3 : 0

                MapLabel {
                    id: paper

                    anchors.centerIn: parent
                    part: "wallpaper"
                    named: root.named
                    ink: wallpaper.ink
                }
            }
        }

        MapBlock {
            id: sidebar

            part: "sidebar"
            map: root
            present: SettingsState.v("sidebar")
            width: Math.max(38, root.unit * 9)
            height: parent.height
            topLeft: glass.corner
            bottomLeft: glass.corner
            topRight: 0
            bottomRight: 0

            Icon {
                id: rail

                anchors.horizontalCenter: parent.horizontalCenter
                y: root.gap
                name: sidebar.place.icon
                fill: 1
                size: 22
                color: sidebar.ink
            }

            Item {
                y: rail.y + rail.height + Appearance.padding.small
                width: parent.width
                height: railName.implicitWidth

                StyledText {
                    id: railName

                    Accessible.ignored: true
                    anchors.centerIn: parent
                    rotation: -90
                    visible: root.named
                    text: sidebar.place.name
                    font.weight: Font.Bold
                    color: sidebar.ink
                }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.gap
                spacing: Math.max(4, root.unit * 1.6)

                Repeater {
                    model: root.unit > 3 ? 5 : 3

                    delegate: SquircleRect {
                        required property int index

                        width: Math.max(6, root.unit * 2.4)
                        height: index === 1 ? width * 2 : width
                        pill: "object"
                        color: index === 1 ? sidebar.ink : sidebar.faint
                    }
                }
            }
        }

        MapBlock {
            id: windows

            part: "windows"
            map: root
            plain: true
            x: sidebar.width + root.gap
            y: root.gap
            width: glass.width * 0.27
            height: glass.height - root.gap * 2

            Repeater {
                model: 2

                delegate: SquircleRect {
                    id: pane

                    required property int index

                    readonly property real split: Math.round(windows.height * 0.62)

                    y: pane.index ? pane.split + root.gap / 2 : 0
                    width: windows.width
                    height: pane.index ? windows.height - y : pane.split - root.gap / 2
                    radius: windows.radius
                    color: windows.skin
                    stroke: windows.hot ? Appearance.colour.text : "transparent"
                    strokeWidth: windows.hot ? 3 : 0

                    SquircleRect {
                        id: strip

                        x: root.gap
                        y: root.gap
                        width: parent.width - root.gap * 2
                        height: pane.index ? root.titled * 0.6 : root.titled
                        radius: windows.radius * 0.7
                        color: windows.faint

                        MapLabel {
                            x: Math.max(6, root.gap * 0.7)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: pane.index === 0
                            part: "windows"
                            named: root.named
                            ink: windows.ink
                        }
                    }

                    Column {
                        x: root.gap * 1.5
                        y: strip.y + strip.height + root.gap
                        spacing: Math.max(6, root.unit * 3)

                        Repeater {
                            model: [0.9, 0.7, 0.8, 0.5].slice(0, Math.max(0, Math.floor((pane.height - strip.y - strip.height - root.gap * 1.5) / (Math.max(4, root.unit * 1.7) + Math.max(6, root.unit * 3)))))

                            delegate: Bar {
                                required property real modelData

                                width: (pane.width - root.gap * 3) * modelData
                                color: windows.faint
                            }
                        }
                    }
                }
            }
        }

        MapBlock {
            id: launcher

            readonly property real start: windows.x + windows.width + root.gap
            readonly property real room: widgets.x - root.gap - launcher.start

            part: "launcher"
            map: root
            width: Math.min(launcher.room, glass.width * 0.34)
            height: glass.height * 0.46
            x: launcher.start + (launcher.room - width) / 2
            y: glass.height * 0.26

            SquircleRect {
                id: field

                x: root.gap
                y: root.gap
                width: parent.width - root.gap * 2
                height: root.titled
                radius: launcher.radius * 0.7
                color: launcher.faint

                MapLabel {
                    x: Math.max(6, root.gap * 0.7)
                    anchors.verticalCenter: parent.verticalCenter
                    part: "launcher"
                    named: root.named
                    ink: launcher.ink
                }
            }

            Column {
                id: found

                readonly property real each: Math.max(8, root.unit * 5)

                x: root.gap * 1.5
                y: field.y + field.height + root.gap
                spacing: Math.max(5, root.unit * 2.4)

                Repeater {
                    model: Math.max(0, Math.min(4, Math.floor((launcher.height - found.y) / (found.each + found.spacing))))

                    delegate: Row {
                        id: line

                        required property int index

                        spacing: root.gap

                        SquircleRect {
                            width: found.each
                            height: found.each
                            radius: found.each * 0.3
                            color: line.index ? launcher.faint : launcher.ink
                        }

                        Bar {
                            anchors.verticalCenter: parent.verticalCenter
                            width: (launcher.width - root.gap * 4 - found.each) * [0.8, 0.55, 0.7, 0.45][line.index]
                            color: line.index ? launcher.faint : launcher.ink
                        }
                    }
                }
            }
        }

        MapBlock {
            id: notifications

            readonly property bool island: SettingsState.v("notifPlace") === "island"

            part: "notifications"
            map: root
            width: Math.min(launcher.room, Math.max(bell.full + root.gap * 2, glass.width * 0.22))
            height: Math.max(34, root.unit * 12)
            x: notifications.island ? launcher.x + (launcher.width - width) / 2 : glass.width - width
            topLeft: 0
            topRight: notifications.island ? 0 : glass.corner
            bottomRight: notifications.island ? notifications.radius : 0

            MapLabel {
                id: bell

                anchors.centerIn: parent
                part: "notifications"
                named: root.named
                ink: notifications.ink
            }
        }

        MapBlock {
            id: widgets

            readonly property int cards: 3

            part: "widgets"
            map: root
            plain: true
            width: glass.width * 0.22
            x: glass.width - width - root.gap
            y: notifications.island ? root.gap : notifications.height + root.gap
            height: glass.height * 0.62 - y

            Repeater {
                model: widgets.cards

                delegate: SquircleRect {
                    id: card

                    required property int index

                    readonly property real small: (widgets.height - root.gap * 2) * 0.27

                    y: card.index ? widgets.height - (widgets.cards - card.index) * small - (widgets.cards - 1 - card.index) * root.gap : 0
                    width: widgets.width
                    height: card.index ? small : widgets.height - (small + root.gap) * 2
                    radius: Math.min(widgets.radius, height / 3)
                    color: widgets.skin
                    stroke: widgets.hot ? Appearance.colour.text : "transparent"
                    strokeWidth: widgets.hot ? 3 : 0

                    MapLabel {
                        x: root.gap
                        y: root.gap
                        visible: card.index === 0
                        part: "widgets"
                        named: root.named
                        ink: widgets.ink
                    }

                    Bar {
                        x: root.gap
                        y: card.index ? (card.height - height) / 2 : card.height - height - root.gap
                        width: (card.width - root.gap * 2) * [0.9, 0.75, 0.5][card.index]
                        color: widgets.faint
                    }
                }
            }
        }

        MapBlock {
            id: arc

            readonly property real reach: glass.height * 0.15
            readonly property real band: Math.max(12, root.unit * 6)

            part: "arc"
            map: root
            plain: true
            present: SettingsState.v("arcEdge")
            width: arc.reach + arc.band / 2 + (name.words ? name.width + root.gap / 2 : 0)
            height: arc.reach * 2 + arc.band
            x: glass.width - width
            y: glass.height - height - root.gap * 0.6

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: arc.skin
                    strokeWidth: arc.band
                    capStyle: ShapePath.FlatCap

                    PathAngleArc {
                        centerX: arc.width
                        centerY: arc.height / 2
                        radiusX: arc.reach
                        radiusY: arc.reach
                        startAngle: 90
                        sweepAngle: 180
                    }
                }
            }

            SquircleRect {
                id: name

                readonly property bool words: root.named

                anchors.verticalCenter: parent.verticalCenter
                width: tag.full + root.gap * 2
                height: Math.max(30, root.unit * 8)
                visible: name.words
                radius: height * 0.3
                color: arc.skin
                stroke: arc.hot ? Appearance.colour.text : "transparent"
                strokeWidth: arc.hot ? 3 : 0

                MapLabel {
                    id: tag

                    anchors.centerIn: parent
                    part: "arc"
                    named: root.named
                    ink: arc.ink
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                x: arc.width - width - 2
                visible: !name.words
                name: arc.place.icon
                fill: 1
                size: Math.min(22, arc.reach - arc.band / 2 - 2)
                color: arc.lit ? arc.hue : Appearance.colour.textDim
            }
        }
    }
}
