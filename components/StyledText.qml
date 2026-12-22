import QtQuick
import qs.config

Text {
    id: root

    Accessible.role: Accessible.StaticText
    Accessible.name: root.textFormat === Text.PlainText ? root.text : Accessible.stripHtml(root.text)
    Accessible.ignored: root.text === ""

    font.family: Appearance.font.family

    font.pixelSize: Appearance.font.size.small
    renderType: Text.NativeRendering
    color: Appearance.colour.text
    textFormat: Text.PlainText

    lineHeight: Math.round(font.pixelSize * Appearance.font.leading)
    lineHeightMode: Text.FixedHeight
}
