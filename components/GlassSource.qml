import QtQuick
import QtQuick.Effects

Item {
    id: root

    property string source: ""
    property point focusPoint: Qt.point(0.5, 0.5)
    property real softBlur: 6
    property real frostBlur: 48

    property bool warm: false
    property bool settled: false
    readonly property bool engaged: root.source !== "" && root.width > 0 && root.height > 0
    readonly property bool ready: root.engaged && (root.settled || pictureLoader.item?.status === Image.Ready || pictureLoader.item?.status === Image.Loading && root.warm)
    readonly property size fine: Qt.size(Math.max(1, Math.round(root.width / 2)), Math.max(1, Math.round(root.height / 2)))
    readonly property size grain: Qt.size(Math.max(1, Math.round(root.width / 4)), Math.max(1, Math.round(root.height / 4)))
    readonly property string sourceKey: `${root.source}|${root.focusPoint.x},${root.focusPoint.y}|${root.fine.width}x${root.fine.height}`
    readonly property Item soft: softTexture
    readonly property Item frost: frostTexture

    default property alias layers: scene.data

    function rebake(): void {
        settleFrame.left = 0;
        root.settled = false;
    }

    onSourceKeyChanged: {
        if (!root.engaged)
            root.warm = false;
        root.rebake();
    }

    Connections {
        target: root.Window.window

        function onSceneGraphInvalidated(): void {
            root.warm = false;
            root.rebake();
        }
    }

    FrameAnimation {
        id: settleFrame

        property int left: 0

        running: settleFrame.left > 0 && (root.Window.window?.visible ?? false)
        onTriggered: {
            if (--settleFrame.left === 0) {
                root.settled = true;
                Qt.callLater(gc);
            }
        }
    }

    Item {
        id: scene

        width: root.width
        height: root.height

        Item {
            id: pictureHolder

            anchors.fill: parent
            clip: true
            z: -1

            Loader {
                id: pictureLoader

                anchors.fill: parent
                active: root.engaged && !root.settled

                sourceComponent: Item {
                    readonly property int status: picture.status

                    CoverImage {
                        id: picture

                        focusPoint: root.focusPoint
                        source: root.source.startsWith("/") ? `file://${root.source}` : root.source
                        sourceSize: root.fine
                        asynchronous: true
                        cache: false
                        retainWhileLoading: true
                        smooth: true

                        onStatusChanged: if (status === Image.Ready) {
                            root.warm = true;
                            bakedPicture.scheduleUpdate();
                            settleFrame.left = 2;
                        } else if (status !== Image.Loading) {
                            root.warm = false;
                        }
                        Component.onCompleted: if (status === Image.Ready) {
                            root.warm = true;
                            bakedPicture.scheduleUpdate();
                            settleFrame.left = 2;
                        }
                    }
                }
            }
        }

        ShaderEffectSource {
            id: bakedPicture

            anchors.fill: parent
            sourceItem: root.engaged ? pictureHolder : null
            hideSource: true
            live: false
            smooth: true
            textureSize: root.fine
            z: -1
        }
    }

    ShaderEffectSource {
        id: sceneTexture

        width: root.width
        height: root.height
        sourceItem: root.engaged ? scene : null
        hideSource: true
        textureSize: root.fine
        smooth: true
        visible: false
    }

    MultiEffect {
        id: softBlur

        width: root.fine.width
        height: root.fine.height
        source: root.engaged ? sceneTexture : null
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: Math.max(1, Math.round(root.softBlur / 2))
        blur: 1
        visible: false
    }

    MultiEffect {
        id: frostBlur

        width: root.grain.width
        height: root.grain.height
        source: root.engaged ? sceneTexture : null
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: Math.max(1, Math.round(root.frostBlur / 4))
        blur: 1
        blurMultiplier: 1
        visible: false
    }

    ShaderEffectSource {
        id: softTexture

        width: root.fine.width
        height: root.fine.height
        sourceItem: root.engaged ? softBlur : null
        textureSize: root.fine
        smooth: true
        visible: false
    }

    ShaderEffectSource {
        id: frostTexture

        width: root.grain.width
        height: root.grain.height
        sourceItem: root.engaged ? frostBlur : null
        textureSize: root.grain
        smooth: true
        visible: false
    }
}
