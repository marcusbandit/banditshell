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
            readonly property bool ready: image.status === Image.Ready

            CoverImage {
                id: image

                focusPoint: root.focusPoint
                source: root.path
                asynchronous: true

                sourceSize.width: Math.round(root.width * Screen.devicePixelRatio)
                sourceSize.height: Math.round(root.height * Screen.devicePixelRatio)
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
