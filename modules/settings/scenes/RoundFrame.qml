import QtQuick
import qs.config

Item {
    id: root

    property real corner: Appearance.rounding.normal - 4

    layer.enabled: true
    layer.effect: ShaderEffect {
        property real corner: Math.max(0, root.corner)
        property real power: Appearance.rounding.power
        property vector2d extent: Qt.vector2d(root.width, root.height)
        property vector4d crop: Qt.vector4d(0, 0, 1, 1)
        property vector4d notch: Qt.vector4d(0, 0, 0, 0)

        fragmentShader: Qt.resolvedUrl("../../../components/cutoutsquircle.frag.qsb")
    }
}
