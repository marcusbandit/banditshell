pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.components
import qs.config
import qs.services
import "hitboxes.js" as Hitboxes

Loader {
    id: root

    property string name: ""
    property bool table: false

    anchors.fill: parent
    z: 1000000
    active: DebugViews.hitboxes || DebugViews.redraws

    sourceComponent: Item {
        id: view

        readonly property string screenName: view.QsWindow.window?.screen?.name ?? ""
        readonly property string key: Quickshell.screens.length > 1 && view.screenName !== "" ? `${root.name} ${view.screenName}` : root.name
        readonly property var hues: ({
                press: Appearance.colour.debugPress,
                hover: Appearance.colour.debugHover,
                drag: Appearance.colour.debugDrag,
                wheel: Appearance.colour.debugWheel,
                zone: Appearance.colour.debugZone
            })
        readonly property real gap: Appearance.padding.small

        property int frames: 0
        property int own: 0
        property real lastFrame: 0
        property real lastGap: 1000
        property real worst: 0
        property int slow: 0
        property var drawn: []
        property var zones: []
        property string seen: ""
        property int pool: 0

        readonly property var probe: ({
                self: root,
                kinds: obj => view.kindsOf(obj),
                rect: item => item.mapToItem(view, 0, 0, item.width, item.height),
                margin: handler => handler.margin ?? 0,
                zone: item => view.zoneOf(item)
            })

        function take(): var {
            const sample = {
                key: view.key,
                frames: view.frames,
                own: view.own,
                worst: view.worst,
                slow: view.slow,
                shown: !!(view.QsWindow.window?.visible)
            };
            view.frames = 0;
            view.own = 0;
            view.worst = 0;
            view.slow = 0;
            return sample;
        }

        function kindsOf(obj: var): var {
            if (obj instanceof MouseArea)
                return Hitboxes.mouseKinds(obj.acceptedButtons !== Qt.NoButton, obj.hoverEnabled, !!obj.drag.target);
            if (obj instanceof Flickable)
                return obj.interactive ? ["drag", "wheel"] : [];
            if (obj instanceof TextInput || obj instanceof TextEdit)
                return obj.readOnly && !obj.selectByMouse ? [] : ["press"];
            if (obj instanceof TapHandler)
                return ["press"];
            if (obj instanceof HoverHandler || obj instanceof PointHandler)
                return ["hover"];
            if (obj instanceof DragHandler || obj instanceof PinchHandler)
                return ["drag"];
            if (obj instanceof WheelHandler)
                return ["wheel"];
            return [];
        }

        function zoneOf(item: var): var {
            if (typeof item.aimZone !== "function")
                return null;
            return item.aimZone().map(p => item.mapToItem(view, p.x, p.y));
        }

        function regionOf(region: var): var {
            if (!region)
                return null;
            const op = region.intersection === Intersection.Subtract ? "subtract" : region.intersection === Intersection.Intersect ? "intersect" : region.intersection === Intersection.Xor ? "xor" : "combine";
            const shape = region.item ? region.item.mapToItem(view, 0, 0, region.item.width, region.item.height) : {
                x: region.x,
                y: region.y,
                width: region.width,
                height: region.height
            };
            const children = [];
            for (let i = 0; i < (region.regions?.length ?? 0); i++)
                children.push(view.regionOf(region.regions[i]));
            return {
                rect: shape,
                op,
                regions: children
            };
        }

        function scan(): void {
            const found = DebugViews.hitboxes ? Hitboxes.walk(root.parent, view.probe, {
                width: view.width,
                height: view.height
            }) : {
                boxes: [],
                zones: []
            };
            const boxes = Hitboxes.draw(found, view.regionOf(view.QsWindow.window?.mask ?? null));
            const seen = JSON.stringify([boxes, found.zones]);
            if (seen === view.seen)
                return;
            view.seen = seen;
            view.pool = Math.max(view.pool, Math.ceil(boxes.length / 32) * 32);
            view.drawn = boxes;
            view.zones = found.zones;
            view.own++;
        }

        Component.onCompleted: DebugViews.join(view)
        Component.onDestruction: DebugViews.part(view)

        Connections {
            target: DebugViews.redraws ? view.Window.window : null

            function onFrameSwapped(): void {
                view.frames++;
                const now = Date.now();
                const gap = now - view.lastFrame;
                const steady = view.lastGap <= 25;
                view.lastFrame = now;
                view.lastGap = gap;
                if (gap > 250 || !steady)
                    return;
                view.worst = Math.max(view.worst, gap);
                if (gap > 25)
                    view.slow++;
            }
        }

        Connections {
            target: root.table && DebugViews.redraws ? DebugViews : null

            function onRowsChanged(): void {
                view.own++;
            }
        }

        Timer {
            interval: 250
            repeat: true
            running: DebugViews.hitboxes
            triggeredOnStart: true
            onTriggered: view.scan()
            onRunningChanged: if (!running)
                view.scan()
        }

        Repeater {
            model: view.pool

            Item {
                id: box

                required property int index
                readonly property var shape: view.drawn[box.index] ?? null

                visible: box.shape !== null
                x: box.shape?.x ?? 0
                y: box.shape?.y ?? 0
                width: box.shape?.width ?? 0
                height: box.shape?.height ?? 0

                Rectangle {
                    anchors.fill: parent
                    color: view.hues[box.shape?.kinds[0] ?? "press"]
                    opacity: 0.04
                }

                Repeater {
                    model: ["press", "hover", "drag", "wheel"]

                    Rectangle {
                        required property string modelData
                        readonly property int at: box.shape?.kinds.indexOf(modelData) ?? -1

                        visible: at >= 0
                        anchors.fill: parent
                        anchors.margins: Math.max(0, at) * 2
                        color: "transparent"
                        border.width: 1
                        border.color: view.hues[modelData]
                    }
                }
            }
        }

        Repeater {
            model: view.zones

            Item {
                id: zone

                required property var modelData
                readonly property var points: zone.modelData.concat([zone.modelData[0]]).map(p => Qt.point(p.x, p.y))

                anchors.fill: parent

                Shape {
                    anchors.fill: parent
                    opacity: 0.18
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillColor: view.hues.zone

                        PathPolyline {
                            path: zone.points
                        }
                    }
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: 1.5
                        strokeColor: view.hues.zone
                        fillColor: "transparent"

                        PathPolyline {
                            path: zone.points
                        }
                    }
                }
            }
        }

        SquircleRect {
            visible: root.table
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: Appearance.sizes.border + Appearance.padding.large
            anchors.topMargin: Appearance.sizes.border + Appearance.padding.large
            width: card.implicitWidth + view.gap * 4
            height: card.implicitHeight + view.gap * 4
            color: Appearance.colour.surfaceSolid

            Column {
                id: card

                x: view.gap * 2
                y: view.gap * 2
                spacing: view.gap

                Row {
                    visible: DebugViews.hitboxes
                    spacing: view.gap * 2

                    Repeater {
                        model: ["press", "hover", "drag", "wheel", "zone"]

                        Row {
                            id: swatch

                            required property string modelData

                            spacing: view.gap

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Appearance.font.size.small
                                height: Appearance.font.size.small
                                color: "transparent"
                                border.width: 2
                                border.color: view.hues[swatch.modelData]
                            }

                            Text {
                                text: swatch.modelData
                                Accessible.role: Accessible.StaticText
                                Accessible.name: swatch.modelData
                                color: Appearance.colour.text
                                font.family: Appearance.font.family
                                font.pixelSize: Appearance.font.size.small
                            }
                        }
                    }
                }

                Repeater {
                    model: DebugViews.redraws ? DebugViews.rows : []

                    Row {
                        id: row

                        required property var modelData
                        readonly property color tone: row.modelData.level === "constant" ? Appearance.colour.alarm : row.modelData.level === "some" ? Appearance.colour.warning : Appearance.colour.textDim

                        spacing: view.gap * 2

                        Text {
                            width: Appearance.font.size.small * 12
                            elide: Text.ElideRight
                            text: row.modelData.key
                            Accessible.role: Accessible.StaticText
                            Accessible.name: row.modelData.key
                            color: Appearance.colour.text
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.small
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            height: Appearance.font.size.small

                            Repeater {
                                model: row.modelData.history

                                Rectangle {
                                    required property int modelData

                                    y: Appearance.font.size.small - height
                                    width: 3
                                    height: Math.max(1, Math.min(1, modelData / 60) * Appearance.font.size.small)
                                    color: modelData > 0 ? row.tone : Appearance.colour.textGhost
                                }
                            }
                        }

                        Text {
                            width: Appearance.font.size.small * 7
                            horizontalAlignment: Text.AlignRight
                            text: row.modelData.rate > 0 ? `${row.modelData.rate}/s  ${row.modelData.worst} ms  ${row.modelData.slow} slow` : row.modelData.rate
                            Accessible.role: Accessible.StaticText
                            Accessible.name: row.modelData.rate > 0 ? `${row.modelData.rate}/s, ${row.modelData.worst} ms, ${row.modelData.slow} slow` : `${row.modelData.rate}/s`
                            color: row.tone
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.small
                        }
                    }
                }
            }
        }
    }
}
