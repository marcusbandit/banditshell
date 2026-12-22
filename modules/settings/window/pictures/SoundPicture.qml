pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../catalogue.js" as Catalogue

Item {
    id: root

    required property ScreenMap map
    property string shown: ""

    readonly property real level: Math.min(Audio.volume, Audio.maxVolume)
    readonly property bool sounding: !Audio.muted && !!Audio.sink && root.level > 0
    readonly property real box: Math.min(root.map.down * 0.62, root.map.across * 0.22)
    readonly property real startX: root.map.across * 0.06
    readonly property real startY: (root.map.down - root.box) / 2 - root.map.unit * 6
    readonly property int waves: 4
    readonly property bool speaking: ["dictMic", "dictLang", "dictateAsk", "dictOutput"].includes(root.map.recent)
    readonly property real micX: root.map.across * 0.86
    readonly property real micSize: root.box * 0.62

    SquircleRect {
        id: cabinet

        x: root.startX
        y: root.startY
        width: root.box * 0.72
        height: root.box
        radius: root.map.unit * 6
        color: SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: 2

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.box * 0.1
            width: root.box * 0.22
            height: width
            pill: "object"
            color: Appearance.colour.fillStronger
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.box * 0.4
            width: root.box * 0.48
            height: width
            pill: "object"
            color: root.sounding ? Appearance.colour.chosen : Appearance.colour.fillStronger

            Icon {
                anchors.centerIn: parent
                name: !Audio.sink ? "close" : Audio.muted ? "volume_off" : Audio.deviceIcon(Audio.sink)
                fill: 1
                size: parent.width * 0.5
                color: root.sounding ? Appearance.colour.onChosen : Appearance.colour.textDim
            }
        }
    }

    Repeater {
        model: root.waves

        delegate: Shape {
            id: wave

            required property int index

            readonly property real lit: root.sounding ? Math.max(0, Math.min(1, root.level / Audio.maxVolume * root.waves - wave.index)) : 0

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.14 + 0.86 * wave.lit

            ShapePath {
                fillColor: "transparent"
                strokeColor: Audio.maxVolume > 1 && (wave.index + 1) / root.waves * Audio.maxVolume > 1.01 && wave.lit > 0 ? Appearance.colour.warning : Appearance.colour.text
                strokeWidth: Math.max(3, root.map.unit * 1.6)
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: cabinet.x + cabinet.width * 0.7
                    centerY: root.startY + root.box * 0.64
                    radiusX: root.box * (0.36 + 0.17 * wave.index)
                    radiusY: radiusX
                    startAngle: -38
                    sweepAngle: 76
                }
            }
        }
    }

    MapFact {
        x: root.startX
        y: root.startY + root.box + root.map.gap
        icon: Audio.muted ? "volume_off" : "volume_up"
        text: Audio.muted ? "Muted" : `${Math.round(root.level * 100)}%`
        on: root.sounding
        color: SettingsLook.pane
    }

    Row {
        id: ladder

        readonly property int count: Math.max(1, Math.round(Audio.maxVolume / SettingsState.v("volStep")))
        readonly property real room: root.map.across * 0.34

        x: root.map.across * 0.4
        y: root.map.down - root.map.gap * 2 - height
        height: root.map.unit * 14
        spacing: Math.min(6, ladder.room / ladder.count * 0.35)

        Repeater {
            model: ladder.count

            delegate: SquircleRect {
                required property int index

                readonly property real upTo: (index + 1) * SettingsState.v("volStep")

                anchors.bottom: parent?.bottom
                width: ladder.room / ladder.count - ladder.spacing
                height: ladder.height * (0.3 + 0.7 * (index + 1) / ladder.count)
                radius: Math.min(4, width / 2)
                color: root.sounding && root.level > upTo - SettingsState.v("volStep") / 2 ? upTo > 1.001 ? Appearance.colour.warning : Appearance.colour.text : Appearance.colour.fillStronger
            }
        }
    }

    Column {
        x: root.map.across * 0.4
        y: root.map.gap * 2
        spacing: root.map.gap * 0.7

        Repeater {
            model: [["roleSpeakers", "speaker", Audio.speakers], ["roleHeadphones", "headphones", Audio.headphones]].filter(r => r[2])

            delegate: MapFact {
                required property var modelData

                icon: modelData[1]
                text: Audio.deviceLabel(modelData[2])
                on: Audio.sink === modelData[2]
                color: SettingsLook.pane
                room: root.map.across * 0.34
            }
        }

        Repeater {
            model: root.map.down > 230 && !Audio.speakers && !Audio.headphones ? Audio.playing.slice(0, 2) : []

            delegate: MapFact {
                required property var modelData

                icon: "graphic_eq"
                text: Audio.streamLabel(modelData)
                on: !Audio.streamMuted(modelData)
                color: SettingsLook.pane
                room: root.map.across * 0.34
            }
        }
    }

    Item {
        id: mic

        readonly property bool on: !!Audio.source && !Audio.sourceMuted

        x: root.micX - width / 2
        y: root.startY
        width: root.micSize * 0.5
        height: root.micSize

        SquircleRect {
            width: parent.width
            height: parent.height
            pill: "place"
            color: SettingsLook.pane
            stroke: SettingsLook.line
            strokeWidth: 2
            clip: true

            SquircleRect {
                x: 4
                y: parent.height - height - 4
                width: parent.width - 8
                height: Math.max(width, (parent.height - 8) * (SettingsState.v("micLevel") || 0))
                pill: "place"
                visible: mic.on
                color: Appearance.colour.text
            }

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - parent.width * 0.22
                name: root.speaking ? "keyboard_voice" : mic.on ? "mic" : "mic_off"
                fill: 1
                size: parent.width * 0.56
                color: mic.on ? Appearance.colour.onChosen : Appearance.colour.textDim
            }
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.micSize
            width: 4
            height: root.box - root.micSize - 4
            color: Appearance.colour.textDim
        }

        SquircleRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.box - 4
            width: root.micSize * 0.6
            height: 4
            pill: "object"
            color: Appearance.colour.textDim
        }
    }

    MapFact {
        x: Math.min(root.map.across - width - root.map.gap * 1.5, root.micX - width / 2)
        y: root.startY + root.box + root.map.gap
        icon: "mic"
        text: root.map.named ? Catalogue.sentence(SettingsState.inputName) : ""
        on: mic.on
        color: SettingsLook.pane
        room: root.map.named ? root.map.across * 0.24 : 44
    }

    MapFact {
        anchors.right: parent.right
        anchors.rightMargin: root.map.gap * 1.5
        y: root.map.gap * 2
        visible: root.speaking
        icon: Catalogue.ROW_BY_KEY[root.map.recent]?.icon ?? "mic"
        text: root.speaking ? Catalogue.sentence(String(SettingsState.changes[0]?.to ?? "")) : ""
        loud: true
        room: root.map.across * 0.4
    }

    ChangedFact {
        map: root.map
        keys: ["wheelSeek", "seekSmall", "seekLarge", "output"]
    }
}
