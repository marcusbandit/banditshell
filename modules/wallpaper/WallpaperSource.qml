pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import "../../components/cover.js" as Cover

Item {
    id: root

    property string path: ""

    property point focusPoint: Qt.point(0.5, 0.5)

    property bool playing: true

    property bool audible: false

    readonly property string kind: Wallpaper.kindOf(root.path)

    readonly property bool ready: loader.item?.ready ?? false

    readonly property bool blank: root.kind === "audio"

    Loader {
        id: loader

        anchors.fill: parent

        sourceComponent: {
            if (!root.path)
                return null;
            if (root.kind === "motion")
                return motion;
            if (root.kind === "video" || root.kind === "audio")
                return played;

            return still;
        }
    }

    Component {
        id: still

        Item {
            id: stage

            property bool settled: false
            property bool grabbed: false
            readonly property bool ready: stage.grabbed || (imageLoader.item?.status === Image.Ready)
            readonly property size pixelSize: Qt.size(Math.max(1, Math.round(root.width * Screen.devicePixelRatio)), Math.max(1, Math.round(root.height * Screen.devicePixelRatio)))
            readonly property string sourceKey: `${root.path}|${root.focusPoint.x},${root.focusPoint.y}|${stage.pixelSize.width}x${stage.pixelSize.height}`

            function rebake(): void {
                settleFrame.left = 0;
                stage.settled = false;
            }

            function scheduleCapture(): void {
                if (!stage.visible)
                    return;
                baked.scheduleUpdate();
                settleFrame.left = 2;
            }

            onSourceKeyChanged: stage.rebake()
            onVisibleChanged: if (stage.visible && !stage.settled && imageLoader.item?.status === Image.Ready)
                stage.scheduleCapture()

            Connections {
                target: stage.Window.window

                function onSceneGraphInvalidated(): void {
                    stage.grabbed = false;
                    stage.rebake();
                }

                function onVisibleChanged(): void {
                    if (stage.Window.window?.visible && !stage.grabbed)
                        stage.rebake();
                }
            }

            FrameAnimation {
                id: settleFrame

                property int left: 0

                running: settleFrame.left > 0 && stage.visible && (stage.Window.window?.visible ?? false)
                onTriggered: {
                    if (--settleFrame.left === 0) {
                        stage.grabbed = true;
                        stage.settled = true;
                        Qt.callLater(gc);
                    }
                }
            }

            Item {
                id: holder

                anchors.fill: parent
                clip: true

                Loader {
                    id: imageLoader

                    anchors.fill: parent
                    active: !stage.settled && root.path !== "" && root.width > 0 && root.height > 0

                    sourceComponent: Item {
                        readonly property int status: image.status

                        CoverImage {
                            id: image

                            focusPoint: root.focusPoint
                            source: root.path
                            asynchronous: true
                            cache: false
                            sourceSize: stage.pixelSize

                            onStatusChanged: if (status === Image.Ready)
                                stage.scheduleCapture()
                            Component.onCompleted: if (status === Image.Ready)
                                stage.scheduleCapture()
                        }
                    }
                }
            }

            ShaderEffectSource {
                id: baked

                anchors.fill: parent
                sourceItem: holder
                hideSource: true
                live: false
                smooth: true
                textureSize: stage.pixelSize
            }
        }
    }

    Component {
        id: motion

        Item {
            readonly property bool ready: moving.status === AnimatedImage.Ready

            AnimatedImage {
                id: moving

                readonly property var place: Cover.placed(moving.implicitWidth, moving.implicitHeight, root.width, root.height, root.focusPoint, Screen.devicePixelRatio)

                x: moving.place.x
                y: moving.place.y
                width: moving.place.width
                height: moving.place.height
                source: root.path
                fillMode: AnimatedImage.PreserveAspectCrop
                asynchronous: true
                cache: false

                paused: !root.playing
            }
        }
    }

    Component {
        id: played

        Loader {
            id: playback

            readonly property bool ready: playback.item?.ready ?? false

            anchors.fill: parent
            source: Qt.resolvedUrl("WallpaperPlayback.qml")

            onLoaded: {
                playback.item.playing = Qt.binding(() => root.playing);
                playback.item.audible = Qt.binding(() => root.audible);
                playback.item.blank = Qt.binding(() => root.blank);
                playback.item.focusPoint = Qt.binding(() => root.focusPoint);
                playback.item.path = Qt.binding(() => root.path);
            }
        }
    }
}
