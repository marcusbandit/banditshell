pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "../../components/font-axes.js" as FontAxes
import "weather-icon.js" as Glyphs

Item {
    id: root

    property string name: ""
    property real size: Appearance.font.iconSize
    property color colour: Appearance.colour.text
    property bool tinted: true
    property real fill: 1

    readonly property var layers: root.tinted ? Glyphs.look(root.name) : []
    readonly property bool layered: root.layers.length > 1
    readonly property real unit: root.size / Glyphs.EM

    function toneOf(tone: string, alpha: real): color {
        const c = !root.tinted ? root.colour : tone === "sun" ? Appearance.colour.weatherSun : tone === "moon" ? Appearance.colour.weatherMoon : tone === "rain" ? Appearance.colour.weatherRain : tone === "snow" ? Appearance.colour.weatherSnow : root.colour;
        return Qt.alpha(c, alpha);
    }

    implicitWidth: root.size
    implicitHeight: root.size

    Icon {
        anchors.centerIn: parent
        visible: !root.layered
        name: root.layered ? "" : root.layers.length === 1 ? root.layers[0].glyph : root.name
        size: root.size
        fill: root.fill
        color: root.toneOf(root.layers.length === 1 ? root.layers[0].tone : "plain", root.colour.a)
    }

    Item {
        anchors.fill: parent
        visible: root.layered
        opacity: root.colour.a
        layer.enabled: root.layered

        Repeater {
            model: root.layered ? root.layers : []

            delegate: Item {
                id: part

                required property var modelData

                readonly property real side: (part.modelData.box[2] - part.modelData.box[0]) * root.unit

                anchors.fill: parent

                Repeater {
                    model: part.modelData.clip

                    delegate: Item {
                        id: window

                        required property var modelData

                        x: window.modelData[0] * root.unit
                        y: window.modelData[1] * root.unit
                        width: (window.modelData[2] - window.modelData[0]) * root.unit
                        height: (window.modelData[3] - window.modelData[1]) * root.unit
                        clip: true

                        Text {
                            x: part.modelData.box[0] * root.unit - window.x
                            y: part.modelData.box[1] * root.unit - window.y
                            width: part.side
                            height: part.side
                            text: part.modelData.glyph
                            font.family: Appearance.font.icon
                            font.pixelSize: part.side
                            font.variableAxes: ({
                                    opsz: 48,
                                    FILL: FontAxes.between(0, 1, root.fill)
                                })
                            renderType: Text.CurveRendering
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: root.toneOf(part.modelData.tone, 1)
                        }
                    }
                }
            }
        }
    }
}
