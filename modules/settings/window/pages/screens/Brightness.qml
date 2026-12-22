pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.sound
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property bool ready: SettingsState.brightnessMissing === ""
    readonly property real least: Math.max(1, Math.round(Display.floor * 100))

    Item {
        id: all

        property var row: Places.rowFor("level")

        width: parent.width
        height: 56
        opacity: root.ready ? 1 : Appearance.opacity.disabled

        PageSetting {
            Accessible.ignored: true
            anchors.fill: parent
            headed: false
            row: all.row
            z: -1
        }

        SettingsPlate {
            id: sun

            size: 56
            icon: "brightness_6"
        }

        StyledText {
            id: name

            x: sun.width + 20
            y: 2
            text: "Brightness"
            font.weight: Font.DemiBold
        }

        StyledText {
            anchors.right: parent.right
            y: 2
            text: root.ready ? `${SettingsState.v("level")}%` : Catalogue.sentence(SettingsState.brightnessMissing)
            color: Appearance.colour.textDim
        }

        SettingsTrack {
            Accessible.name: "Brightness"
            x: name.x
            y: 2 + Appearance.font.line.small + 2
            width: parent.width - x
            enabled: root.ready
            value: SettingsState.v("level")
            from: root.least
            to: 100
            wheelStep: 5
            onMoved: v => SettingsState.set("level", v)
        }
    }

    Column {
        y: all.height + 12
        x: 76
        width: parent.width - x
        visible: Display.displays.length > 1
        height: visible ? implicitHeight : 0

        Repeater {
            model: Display.displays

            delegate: Item {
                id: one

                required property var modelData

                readonly property int level: Math.round(Display.levelOf(one.modelData) * 100)

                width: parent?.width ?? 0
                height: 36

                StyledText {
                    width: 120
                    anchors.verticalCenter: parent.verticalCenter
                    text: one.modelData.name || one.modelData.model
                    color: Appearance.colour.textDim
                    elide: Text.ElideRight
                }

                SettingsTrack {
                    Accessible.name: `Brightness of ${one.modelData.name || one.modelData.model}`
                    x: 128
                    width: parent.width - x - 64
                    anchors.verticalCenter: parent.verticalCenter
                    value: Display.levelKnown ? one.level : 100
                    from: root.least
                    to: 100
                    wheelStep: 5
                    onMoved: v => Display.setDisplayLevel(one.modelData, v / 100)
                }

                StyledText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Display.levelKnown ? `${one.level}%` : ""
                    color: Appearance.colour.textDim
                }
            }
        }
    }
}
