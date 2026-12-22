import QtQuick
import QtQuick.Effects
import qs.config
import qs.components

StyledText {
    id: amount

    property var metal: null
    property color plain: Appearance.colour.text

    color: amount.metal ? amount.metal.body : amount.plain

    layer.enabled: !!amount.metal && GraphicsInfo.api !== GraphicsInfo.Software
    layer.samplerName: "maskSource"
    layer.effect: MultiEffect {
        source: amountMetal
        maskEnabled: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        id: amountMetal

        anchors.fill: parent
        visible: false
        gradient: Gradient {
            GradientStop {
                position: 0.25
                color: amount.metal?.shine ?? amount.plain
            }
            GradientStop {
                position: 0.5
                color: amount.metal?.body ?? amount.plain
            }
            GradientStop {
                position: 0.56
                color: amount.metal?.dusk ?? amount.plain
            }
            GradientStop {
                position: 0.8
                color: amount.metal?.shine ?? amount.plain
            }
        }
    }
}
