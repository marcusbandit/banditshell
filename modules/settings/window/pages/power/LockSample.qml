import QtQuick
import QtQuick.Effects
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Item {
    id: root

    property real radius: Appearance.rounding.normal
    property string screen: Settings.screenName
    property real unit: root.height / 100
    property real lift: 0

    readonly property string face: Wallpaper.enabled ? Wallpaper.faceOf(Wallpaper.shownOn(root.screen)) : ""
    readonly property bool stacked: SettingsState.v("lockClock") === "stacked"
    readonly property var now: new Date(SettingsState.tick)

    clip: true

    component Even: Follow {
        speed: Appearance.animation.trackSpeed
        epsilon: 0.004
        startsAtTarget: true
    }

    Even {
        id: blurred

        target: Number(SettingsState.v("lockBlur"))
    }

    Even {
        id: dimmed

        target: Number(SettingsState.v("lockDim"))
    }

    Even {
        id: greyed

        target: Number(SettingsState.v("lockDesat"))
    }

    SquircleRect {
        id: shape

        anchors.fill: parent
        radius: root.radius
        color: Appearance.colour.ink
        layer.enabled: true
        visible: false
    }

    Item {
        id: paper

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            color: Appearance.colour.ink
        }

        CoverImage {
            source: root.face
            asynchronous: true
            focusPoint: Wallpaper.focusOn(root.screen, Wallpaper.shownOn(root.screen))
            sourceSize.width: 1200
        }
    }

    MultiEffect {
        id: soft

        anchors.fill: parent
        source: paper
        blurEnabled: true
        blurMax: 32
        blur: blurred.value * Math.min(1, root.height / 420)
        saturation: -greyed.value
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: shape
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    SquircleRect {
        anchors.fill: parent
        radius: root.radius
        color: Appearance.colour.ink
        opacity: Math.min(1, dimmed.value * 0.6 + (Appearance.light ? 0.2 : 0))
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.lift
        spacing: root.unit * (root.stacked ? 3 : 5)

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: -root.unit * 7

            Repeater {
                model: root.stacked ? [TimeFormat.hourPart(root.now), TimeFormat.minutePart(root.now)] : [`${TimeFormat.hourPart(root.now)}:${TimeFormat.minutePart(root.now)}`]

                delegate: StyledText {
                    required property string modelData

                    Accessible.ignored: true
                    anchors.horizontalCenter: parent?.horizontalCenter
                    text: modelData
                    font.family: Appearance.font.lock
                    font.pixelSize: Math.max(8, root.unit * (root.stacked ? 20 : 24))
                    color: Appearance.colour.paper
                }
            }
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.unit * 58
            height: root.unit * 12
            pill: "object"
            color: Qt.alpha(Appearance.colour.paper, 0.16)

            Icon {
                anchors.centerIn: parent
                name: "lock"
                fill: 1
                size: Math.max(8, root.unit * 7)
                color: Appearance.colour.paper
            }
        }
    }
}
