import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings
import qs.services

MapBlock {
    id: root

    readonly property color sky: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.06)
    readonly property bool shows: SettingsState.v("wallOn")
    readonly property string face: root.shows ? Wallpaper.faceOf(Wallpaper.shownOn(root.map.screen)) : ""
    readonly property point centred: Wallpaper.focusOn(root.map.screen, Wallpaper.shownOn(root.map.screen))

    part: "wallpaper"
    plain: true
    stays: true
    present: root.shows
    rest: Qt.rect(0, 0, root.map.across, root.map.down)

    SquircleRect {
        anchors.fill: parent
        radius: root.map.corner
        color: root.sky
    }

    Item {
        anchors.fill: parent
        visible: !root.face

        SquircleRect {
            x: root.map.across * 0.6
            y: root.map.down * 0.5
            width: root.map.unit * 17
            height: width
            pill: "object"
            color: Appearance.blend(root.sky, Appearance.colour.paper, 0.4 * 0.45)
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: Appearance.blend(root.sky, Appearance.colour.paper, 0.4 * 0.2)
                strokeColor: "transparent"

                PathSvg {
                    path: {
                        const w = root.map.across;
                        const h = root.map.down;
                        const c = root.map.corner * 0.75;
                        return `M 0 ${h * 0.72} C ${w * 0.2} ${h * 0.5} ${w * 0.32} ${h * 0.62} ${w * 0.5} ${h * 0.74} S ${w * 0.82} ${h * 0.56} ${w} ${h * 0.7} V ${h - c} Q ${w} ${h} ${w - c} ${h} H ${c} Q 0 ${h} 0 ${h - c} Z`;
                    }
                }
            }

            ShapePath {
                fillColor: Appearance.blend(root.sky, Appearance.colour.paper, 0.4 * 0.36)
                strokeColor: "transparent"

                PathSvg {
                    path: {
                        const w = root.map.across;
                        const h = root.map.down;
                        const c = root.map.corner * 0.75;
                        return `M 0 ${h * 0.92} C ${w * 0.25} ${h * 0.86} ${w * 0.4} ${h * 0.96} ${w * 0.6} ${h * 0.84} S ${w * 0.9} ${h * 0.82} ${w} ${h * 0.88} V ${h - c} Q ${w} ${h} ${w - c} ${h} H ${c} Q 0 ${h} 0 ${h - c} Z`;
                    }
                }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.face !== ""

        sourceComponent: Item {
            clip: true

            Image {
                id: photo

                readonly property real aspect: implicitHeight > 0 ? implicitWidth / implicitHeight : root.map.across / root.map.down
                readonly property real fitted: Math.min(root.map.across, root.map.down * photo.aspect)
                readonly property real cover: Math.max(root.map.across / photo.fitted, root.map.down / (photo.fitted / photo.aspect))
                readonly property real needed: Math.max(photo.aspect / root.map.aspect, root.map.aspect / photo.aspect)
                readonly property real grown: photo.cover * Math.min(1, SettingsState.v("wallFit") / photo.needed)

                x: (root.map.across - width) * (width > root.map.across ? root.centred.x : 0.5)
                y: (root.map.down - height) * (height > root.map.down ? root.centred.y : 0.5)
                width: photo.fitted * photo.grown
                height: width / photo.aspect
                source: root.face
                sourceSize.width: 1280
                asynchronous: true
                fillMode: Image.Stretch
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Appearance.colour.surfaceSolid, 0.4 * (1 - root.focal))
            }
        }
    }

    SquircleRect {
        x: root.map.labelX + (root.map.labelRoom - width) / 2
        y: root.map.down - height - root.map.gap
        width: paper.width + root.map.gap * 2
        height: Math.max(30, root.map.unit * 8)
        radius: height * 0.3
        visible: !root.map.told && !root.away
        color: root.skin
        stroke: root.outline
        strokeWidth: root.outlineWidth

        MapLabel {
            id: paper

            anchors.centerIn: parent
            part: "wallpaper"
            named: root.map.named
            ink: root.ink
        }
    }
}
