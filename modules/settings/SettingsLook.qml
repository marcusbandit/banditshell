pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    readonly property int head: 80
    readonly property int foot: 64
    readonly property int row: 80
    readonly property int control: 40
    readonly property int controlWidth: 248
    readonly property int plate: 44
    readonly property int glyph: 24
    readonly property int gap: 8
    readonly property int pad: 18
    readonly property int margin: 24
    readonly property int column: 760
    readonly property int named: 600
    readonly property int tallest: 1016

    readonly property color orange: Appearance.blend(Appearance.hue.ansi.red, Appearance.hue.ansi.yellow, 0.5)
    readonly property color violet: Appearance.blend(Appearance.hue.ansi.blue, Appearance.hue.ansi.magenta, 0.5)

    readonly property var hues: ({
            sidebar: Appearance.hue.ansi.blue,
            launcher: Appearance.hue.ansi.magenta,
            notifications: Appearance.hue.ansi.yellow,
            widgets: Appearance.hue.ansi.green,
            windows: Appearance.hue.ansi.cyan,
            wallpaper: root.violet,
            quick: root.orange,
            internet: Appearance.hue.network,
            sound: Appearance.hue.sound,
            screens: Appearance.hue.light,
            colours: root.orange,
            bluetooth: Appearance.hue.bluetooth,
            input: Appearance.hue.input,
            power: Appearance.hue.battery,
            apps: root.violet
        })

    readonly property color hue: Appearance.colour.chosen
    readonly property color line: Qt.alpha(Appearance.colour.text, Appearance.light ? 0.36 : 0.24)
    readonly property color pane: Qt.alpha(Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, Appearance.oled ? 0 : 0.07), Appearance.surfaceAlpha)

    function hueOf(place: string): color {
        return Appearance.huedOr(root.hues[place] ?? Appearance.colour.text, Appearance.colour.text);
    }

    function inkOn(c: color): color {
        const dark = Appearance.colour.ink.hslLightness < Appearance.colour.paper.hslLightness ? Appearance.colour.ink : Appearance.colour.paper;
        const light = dark === Appearance.colour.ink ? Appearance.colour.paper : Appearance.colour.ink;
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.5 ? dark : light;
    }
}
