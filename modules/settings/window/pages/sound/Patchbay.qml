pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "streams.js" as Streams
import "../../../places.js" as Places

Item {
    id: root

    property var row: ({})

    readonly property var apps: Streams.apps(Audio.playing.concat(Audio.recording).map(n => ({
                node: n,
                name: Audio.streamLabel(n),
                binary: Audio.streamBinary(n),
                listening: Audio.recording.includes(n)
            })))
    readonly property var sinks: Audio.sinks
    readonly property bool split: root.width >= 460
    readonly property real gap: root.split ? Math.max(48, root.width * 0.12) : 0
    readonly property real devicesWide: root.split ? Math.max(150, root.width * 0.3) : root.width
    readonly property real appsWide: root.split ? root.width - root.gap - root.devicesWide : root.width
    readonly property real strip: 64
    readonly property real step: root.strip + 8
    readonly property real appsTall: Math.max(1, root.apps.length) * root.step - 8
    readonly property real sinksTall: Math.max(1, root.sinks.length) * root.step - 8
    readonly property real span: Math.max(root.appsTall, root.sinksTall)
    readonly property real appsTop: root.split ? (root.span - root.appsTall) / 2 : root.sinksTall + 20
    readonly property real sinksTop: root.split ? (root.span - root.sinksTall) / 2 : 0

    implicitHeight: root.split ? root.span : root.appsTop + root.appsTall

    function middle(sink: var): real {
        return root.sinksTop + Math.max(0, root.sinks.indexOf(sink)) * root.step + root.strip / 2;
    }

    Repeater {
        model: root.split ? root.apps.filter(a => !a.listening) : []

        delegate: Shape {
            id: wire

            required property var modelData
            required property int index

            readonly property var target: Audio.deviceOf(wire.modelData.nodes[0]) ?? null
            readonly property bool heard: !!wire.target && !Audio.muted && !wire.modelData.nodes.every(n => Audio.streamMuted(n))
            readonly property real from: root.appsTop + wire.index * root.step + root.strip / 2

            anchors.fill: parent
            visible: !!wire.target && root.sinks.includes(wire.target)
            preferredRendererType: Shape.CurveRenderer

            Follow {
                id: end

                target: root.middle(wire.target)
                speed: Appearance.animation.revealSpeed
                startsAtTarget: true
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: wire.heard ? Appearance.colour.text : Appearance.colour.textGhost
                strokeWidth: wire.heard ? 3 : 2
                capStyle: ShapePath.RoundCap
                startX: root.appsWide + 4
                startY: wire.from

                PathCubic {
                    x: root.appsWide + root.gap - 4
                    y: end.value
                    control1X: root.appsWide + root.gap * 0.55
                    control1Y: wire.from
                    control2X: root.appsWide + root.gap * 0.45
                    control2Y: end.value
                }
            }
        }
    }

    SquircleRect {
        y: root.appsTop
        width: root.appsWide
        height: root.strip
        visible: root.apps.length === 0
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill

        Row {
            anchors.centerIn: parent
            spacing: Appearance.padding.normal

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "music_off"
                color: Appearance.colour.textDim
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Nothing is playing"
                color: Appearance.colour.textDim
            }
        }
    }

    Repeater {
        model: root.apps

        delegate: SquircleRect {
            id: app

            required property var modelData
            required property int index

            readonly property var node: app.modelData.nodes[0]
            readonly property bool muted: app.modelData.nodes.every(n => Audio.streamMuted(n))
            readonly property real level: Math.max(...app.modelData.nodes.map(n => Audio.streamVolume(n)))

            function routes(): void {
                const at = Audio.deviceOf(app.node);
                SettingsView.askMenu(app, root.sinks.map(sink => ({
                            icon: Audio.deviceIcon(sink),
                            label: Audio.deviceLabel(sink),
                            run: () => app.modelData.nodes.forEach(n => Audio.route(n, sink))
                        })).concat([{
                        icon: "restart_alt",
                        label: "Follow the main output",
                        apart: true,
                        run: () => app.modelData.nodes.forEach(n => Audio.route(n, null))
                    }]), root.sinks.indexOf(at));
            }

            Accessible.role: Accessible.ListItem
            Accessible.name: app.modelData.name
            y: root.appsTop + app.index * root.step
            width: root.appsWide
            height: root.strip
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
            rim: 0.7

            TapHandler {
                acceptedButtons: Qt.RightButton
                enabled: !app.modelData.listening
                onTapped: app.routes()
            }

            AppMark {
                id: mark

                x: 14
                anchors.verticalCenter: parent.verticalCenter
                size: 28
                spec: AppIcons.markFor(app.modelData.binary || app.modelData.name, "colour")
                fallback: app.modelData.listening ? "mic" : "graphic_eq"
                opacity: app.muted ? Appearance.opacity.disabled : 1
            }

            StyledText {
                id: title

                x: 54
                y: 8
                width: tools.x - x - 4
                text: app.modelData.name
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            SettingsTrack {
                Accessible.name: app.modelData.name
                x: 54
                y: 30
                width: tools.x - x - 8
                value: Math.min(1, app.level)
                step: 0.01
                wheelStep: SettingsState.v("volStep")
                hue: app.muted ? Appearance.colour.textFaint : Appearance.colour.chosen
                onMoved: v => app.modelData.nodes.forEach(n => Audio.setStreamVolume(n, v))
            }

            Row {
                id: tools

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                SettingsTool {
                    icon: app.modelData.listening ? app.muted ? "mic_off" : "mic" : app.muted ? "volume_off" : "volume_up"
                    Accessible.name: `${app.muted ? "Unmute" : "Mute"} ${app.modelData.name}`
                    tip: app.muted ? "unmute" : "mute"
                    onClicked: Audio.setStreamsMuted(app.modelData.nodes, !app.muted)
                }

                SettingsTool {
                    visible: !app.modelData.listening && root.sinks.length > 1
                    icon: root.split ? "chevron_right" : Audio.deviceIcon(Audio.deviceOf(app.node))
                    Accessible.name: `${app.modelData.name}, play through`
                    tip: "play through"
                    onClicked: app.routes()
                }
            }
        }
    }

    Item {
        id: devices

        property var row: Places.rowFor("output")

        x: root.width - root.devicesWide
        y: root.sinksTop
        width: root.devicesWide
        height: root.sinksTall

        PageSetting {
            Accessible.ignored: true
            anchors.fill: parent
            headed: false
            row: devices.row
            z: -1
        }

        SquircleRect {
            width: parent.width
            height: root.strip
            visible: root.sinks.length === 0
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill

            StyledText {
                anchors.centerIn: parent
                text: "No speakers"
                color: Appearance.colour.textDim
            }
        }

        Repeater {
            model: root.sinks

            delegate: SquircleRect {
                id: device

                required property var modelData
                required property int index

                readonly property bool on: Audio.sink === device.modelData
                readonly property color ink: Appearance.blend(Appearance.colour.text, Appearance.colour.onChosen, lit.value)

                Accessible.role: Accessible.RadioButton
                Accessible.name: label.text
                Accessible.checkable: true
                Accessible.checked: device.on
                Accessible.onPressAction: SettingsState.set("output", device.modelData.name)
                Accessible.onToggleAction: SettingsState.set("output", device.modelData.name)

                y: device.index * root.step
                width: devices.width
                height: root.strip
                radius: Appearance.rounding.normal
                color: Appearance.blend(tap.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong, Appearance.colour.chosen, lit.value)
                rim: device.on ? 0 : 0.7

                Follow {
                    id: lit

                    target: device.on ? 1 : 0
                    speed: Appearance.animation.revealSpeed
                    epsilon: Appearance.animation.fadeEpsilon
                    startsAtTarget: true
                }

                Icon {
                    id: face

                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    name: Audio.deviceIcon(device.modelData)
                    fill: 1
                    color: device.ink
                }

                StyledText {
                    id: label

                    Accessible.ignored: true
                    x: face.x + face.width + 10
                    width: parent.width - x - 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: Audio.deviceLabel(device.modelData)
                    font.weight: Font.DemiBold
                    color: device.ink
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: tap

                    Accessible.ignored: true
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsState.set("output", device.modelData.name)
                }
            }
        }
    }
}
