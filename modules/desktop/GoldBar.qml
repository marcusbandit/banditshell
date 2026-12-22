import QtQuick
import QtQuick.Effects
import qs.components

SquircleRect {
    id: ingot

    required property var metal

    readonly property color glint: Qt.alpha(ingot.metal.shine, ingot.metal.gleam)
    readonly property color dusk: Qt.alpha(ingot.metal.shade, ingot.metal.gleam * 0.6)

    pill: "object"
    color: ingot.metal.body

    layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
    layer.samplerName: "maskSource"
    layer.effect: MultiEffect {
        source: ingotMetal
        maskEnabled: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        id: ingotMetal

        anchors.fill: parent
        visible: false
        gradient: Gradient {
            GradientStop {
                position: 0
                color: ingot.metal.shine
            }
            GradientStop {
                position: 0.45
                color: ingot.metal.body
            }
            GradientStop {
                position: 1
                color: ingot.metal.shade
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: ingot.dusk
                }
                GradientStop {
                    position: 0.16
                    color: ingot.glint
                }
                GradientStop {
                    position: 0.3
                    color: Qt.alpha(ingot.metal.body, 0)
                }
                GradientStop {
                    position: 0.46
                    color: ingot.dusk
                }
                GradientStop {
                    position: 0.62
                    color: Qt.alpha(ingot.metal.body, 0)
                }
                GradientStop {
                    position: 0.74
                    color: ingot.glint
                }
                GradientStop {
                    position: 1
                    color: ingot.dusk
                }
            }
        }
    }
}
