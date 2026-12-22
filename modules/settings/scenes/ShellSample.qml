pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../../../config/scheme.js" as Scheme

RoundFrame {
    id: root

    property alias named: file.named
    property bool light: Appearance.light
    property bool oled: SettingsState.v("oled") && !root.light
    readonly property real shade: SettingsState.v("surface")
    readonly property string hues: SettingsState.v("hues")
    readonly property var theme: Scheme.dressed(file.theme, root.light, root.oled, root.shade)
    readonly property var labels: SettingsState.v("contrast") ? Config.values.access.contrastLabel : root.light ? Config.values.material.lightLabel : Config.values.material.label

    readonly property real unit: root.height / 100
    readonly property color ink: root.theme.ramp[root.theme.ramp.length - 1]
    readonly property color glass: Appearance.glassOf(root.theme.ramp[Math.round(root.shade)], root.oled ? 1 : 1 - SettingsState.v("surfaceAlpha"))
    readonly property color line: Qt.alpha(root.ink, root.light ? 0.36 : 0.24)
    readonly property real bend: root.unit * 5
    readonly property var marks: [["wifi", root.theme.hues.green], ["bluetooth", root.theme.hues.blue], ["volume_up", root.theme.hues.magenta]]

    readonly property var lines: {
        const t = root.theme;
        const said = t.ramp[9];
        return [[[t.bright, 0.24], [said, 0.38]], [[t.mid, 0.4]], [[said, 0.2], [t.dim, 0.42]], [[said, 0.55]], [[t.alarm, 0.2], [said, 0.28]], [[t.mid, 0.3], [t.bright, 0.16]], [[said, 0.34]]];
    }

    ThemeFile {
        id: file
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    Image {
        anchors.fill: parent
        visible: SettingsState.v("wallOn")
        source: Wallpaper.faceOf(Wallpaper.currentOn(Settings.screenName))
        sourceSize.height: 320
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Rectangle {
        id: rail

        width: root.unit * 15
        height: root.height
        color: root.glass

        Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            color: root.line
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.unit * 8
            spacing: root.unit * 4

            Repeater {
                model: 3

                delegate: SquircleRect {
                    required property int index

                    width: root.unit * 7
                    height: index === 0 ? width * 1.8 : width
                    radius: width * 0.32
                    color: Qt.alpha(root.ink, index === 0 ? root.labels[0] : 0.2)
                }
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.unit * 7
            spacing: root.unit * 4

            Repeater {
                model: root.marks

                delegate: Icon {
                    required property var modelData

                    name: modelData[0]
                    fill: 1
                    size: root.unit * 8.5
                    color: root.hues === "everywhere" ? modelData[1] : Qt.alpha(root.ink, root.labels[1])
                }
            }
        }
    }

    SquircleRect {
        id: work

        x: rail.width + root.unit * 7
        y: root.unit * 8
        width: Math.min(root.unit * 70, root.width - panel.width - rail.width - root.unit * 21)
        height: root.height - y * 2
        radius: root.bend
        color: root.theme.ramp[1]
        stroke: root.theme[SettingsState.v("accent")]
        strokeWidth: Math.max(1.5, root.unit * 1.4)

        Column {
            x: root.unit * 7
            y: root.unit * 9
            spacing: root.unit * 5.5

            Repeater {
                model: root.lines

                delegate: Row {
                    id: words

                    required property var modelData

                    spacing: root.unit * 3

                    Repeater {
                        model: words.modelData

                        delegate: SquircleRect {
                            required property var modelData

                            width: work.width * modelData[1]
                            height: root.unit * 4
                            pill: "place"
                            color: modelData[0]
                        }
                    }
                }
            }
        }
    }

    SquircleRect {
        id: panel

        width: Math.min(root.unit * 56, root.width * 0.38)
        height: root.unit * 62
        x: root.width - width - root.unit * 7
        y: root.unit * 8
        radius: root.bend
        color: root.glass
        stroke: root.line
        strokeWidth: 1

        Repeater {
            model: root.marks

            delegate: SquircleRect {
                id: entry

                required property var modelData
                required property int index

                readonly property bool on: entry.index === 0

                x: root.unit * 4
                y: root.unit * (5 + entry.index * 18)
                width: panel.width - x * 2
                height: root.unit * 16
                radius: root.bend * 0.7
                color: Qt.alpha(root.ink, entry.on ? root.labels[0] : 0.07)

                Icon {
                    id: mark

                    x: root.unit * 4
                    anchors.verticalCenter: parent.verticalCenter
                    name: entry.modelData[0]
                    fill: 1
                    size: root.unit * 9
                    color: entry.on ? root.theme.ramp[0] : root.hues === "off" ? Qt.alpha(root.ink, root.labels[0]) : entry.modelData[1]
                }

                SquircleRect {
                    anchors.verticalCenter: parent.verticalCenter
                    x: mark.x + mark.width + root.unit * 4
                    width: (parent.width - x - root.unit * 5) * [0.8, 1, 0.65][entry.index]
                    height: root.unit * 4
                    pill: "place"
                    color: entry.on ? root.theme.ramp[0] : Qt.alpha(root.ink, root.labels[entry.index ? 1 : 0])
                }
            }
        }
    }
}
