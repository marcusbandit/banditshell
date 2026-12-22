import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SettingsRowFrame {
    id: root

    property string place: ""
    property bool on: true
    property var toggle: null
    property var slider: null
    property var options: []
    property var action: null

    readonly property color hue: SettingsLook.hueOf(root.place)
    readonly property real room: Math.min(SettingsLook.controlWidth, root.width - SettingsLook.pad * 2)

    card: true
    labelMin: 240

    lead: Component {
        SettingsPlate {
            icon: root.icon
            hue: root.hue
            on: root.on
        }
    }

    Loader {
        anchors.verticalCenter: parent.verticalCenter
        active: !!root.slider
        visible: active

        sourceComponent: SettingsTrack {
            Accessible.name: root.label
            width: root.room
            hue: root.hue
            value: root.slider?.value ?? 0
            from: root.slider?.from ?? 0
            to: root.slider?.to ?? 1
            step: root.slider?.step ?? 0.01
            onMoved: v => root.slider.move(v)
        }
    }

    Loader {
        anchors.verticalCenter: parent.verticalCenter
        active: root.options.length > 0
        visible: active

        sourceComponent: SettingsSegments {
            Accessible.name: root.label
            width: Math.min(root.width - SettingsLook.pad * 2, Math.max(root.room, implicitWidth))
            hue: root.hue
            single: true
            options: root.options.map(o => o.name)
            current: root.options.findIndex(o => o.on)
            onPicked: i => root.options[i].pick()
        }
    }

    Loader {
        anchors.verticalCenter: parent.verticalCenter
        active: !!root.action
        visible: active

        sourceComponent: SettingsButton {
            Accessible.name: root.action.name
            implicitHeight: SettingsLook.control
            text: root.action.name
            onClicked: root.action.run()
        }
    }

    Loader {
        anchors.verticalCenter: parent.verticalCenter
        active: !!root.toggle
        visible: active

        sourceComponent: Toggle {
            Accessible.name: root.label
            zoom: 1.15
            hue: root.hue
            ink: SettingsLook.inkOn(root.hue)
            checked: !!root.toggle?.on
            onToggled: root.toggle.flip()
        }
    }
}
