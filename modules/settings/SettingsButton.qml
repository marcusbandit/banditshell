import QtQuick
import qs.config
import qs.components

Button {
    Accessible.name: [text, detail].filter(part => part !== "").join(" ")

    size: 0
    radiusLeft: Appearance.rounding.small
    radiusRight: Appearance.rounding.small
}
