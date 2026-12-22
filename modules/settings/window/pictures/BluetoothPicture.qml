pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.widgets
import qs.modules.settings.window

Item {
    id: root

    required property ScreenMap map
    property string shown: ""

    readonly property bool on: !!SettingsState.v("bt")
    readonly property bool visibleToAll: root.on && !!SettingsState.v("btVisible")
    readonly property real hub: Math.max(48, root.map.unit * 22)
    readonly property real midX: root.map.across / 2
    readonly property real midY: root.map.down / 2
    readonly property var near: root.on ? Bluetooth.devices.filter(d => d.connected).slice(0, 4) : []
    readonly property var far: root.on ? Bluetooth.known.filter(d => !d.connected && !d.blocked).slice(0, 4) : []

    property int wave: 0

    Timer {
        interval: 360
        repeat: true
        running: root.visibleToAll && !Appearance.lessMotion
        onTriggered: root.wave = (root.wave + 1) % 6
    }

    function spot(index: int, count: int, wide: real, tall: real, shift: real): point {
        const right = index % 2 === 0;
        const line = Math.floor(index / 2);
        const lines = Math.ceil(count / 2);
        const slope = lines === 1 ? shift : -shift + line * shift * 2;
        return Qt.point(root.midX + (right ? 1 : -1) * Math.cos(slope) * wide, root.midY + Math.sin(slope) * tall * (right ? 1 : -1));
    }

    Repeater {
        model: 3

        delegate: SquircleRect {
            id: orbit

            required property int index

            anchors.centerIn: parent
            width: root.map.across * (0.34 + 0.28 * orbit.index)
            height: root.map.down * (0.62 + 0.34 * orbit.index)
            pill: "object"
            color: "transparent"
            stroke: Appearance.colour.textDim
            strokeWidth: 2
            opacity: !root.on ? 0.1 : root.visibleToAll && root.wave === orbit.index ? 1 : 0.34
        }
    }

    Repeater {
        model: root.near

        delegate: Rectangle {
            id: wire

            required property int index

            readonly property point end: root.spot(wire.index, root.near.length, root.map.across * 0.24, root.map.down * 0.42, 0.5)

            x: root.midX
            y: root.midY - 1.5
            width: Math.hypot(wire.end.x - root.midX, wire.end.y - root.midY)
            height: 3
            transformOrigin: Item.Left
            rotation: Math.atan2(wire.end.y - root.midY, wire.end.x - root.midX) * 180 / Math.PI
            color: Appearance.colour.text
        }
    }

    component Sat: Item {
        id: sat

        required property var modelData
        property point at
        property real size: root.map.unit * 17

        x: sat.at.x
        y: sat.at.y

        SquircleRect {
            x: -sat.size / 2
            y: x
            width: sat.size
            height: width
            pill: "object"
            color: Appearance.colour.surfaceSolid
        }

        DeviceOrb {
            x: -width / 2
            y: x
            size: sat.size
            device: sat.modelData
        }

        SquircleRect {
            x: -width / 2
            y: sat.size / 2 + 6
            width: tag.width + 16
            height: tag.height + 6
            visible: root.map.named
            radius: Appearance.rounding.small
            color: SettingsLook.pane
            stroke: SettingsLook.line
            strokeWidth: 1
        }

        StyledText {
            id: tag

            Accessible.ignored: true
            x: -width / 2
            y: sat.size / 2 + 9
            width: Math.min(implicitWidth, root.map.across * 0.22)
            visible: root.map.named
            horizontalAlignment: Text.AlignHCenter
            text: sat.modelData.name
            elide: Text.ElideRight
            font.weight: Font.DemiBold
            color: sat.modelData.connected ? Appearance.colour.text : Appearance.colour.textDim
        }
    }

    Repeater {
        model: root.far

        delegate: Sat {
            required property int index

            at: root.spot(index, root.far.length, root.map.across * 0.36, root.map.down * 0.32, -0.8)
            size: root.map.unit * 13
        }
    }

    Repeater {
        model: root.near

        delegate: Sat {
            required property int index

            at: root.spot(index, root.near.length, root.map.across * 0.24, root.map.down * 0.42, 0.5)
        }
    }

    SquircleRect {
        anchors.centerIn: parent
        width: root.hub
        height: root.hub
        pill: "object"
        color: root.on ? Appearance.colour.chosen : SettingsLook.pane
        stroke: SettingsLook.line
        strokeWidth: root.on ? 0 : 1

        Icon {
            anchors.centerIn: parent
            name: root.on ? "computer" : "bluetooth_disabled"
            fill: 1
            size: root.hub * 0.5
            color: root.on ? Appearance.colour.onChosen : Appearance.colour.textDim
        }
    }

    MapFact {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.midY + root.hub / 2 + root.map.gap
        visible: root.visibleToAll
        icon: "visibility"
        text: SettingsState.btName
        color: SettingsLook.pane
        room: root.map.across * 0.3
    }

    SquircleRect {
        x: root.midX + root.hub * 0.2
        y: root.midY - root.hub * 0.56
        width: root.hub * 0.42
        height: width
        pill: "object"
        visible: root.on
        color: Appearance.colour.surfaceSolid
        stroke: SettingsLook.line
        strokeWidth: 1

        Icon {
            anchors.centerIn: parent
            name: SettingsState.v("btPairable") ? "handshake" : "lock"
            fill: 1
            size: parent.width * 0.62
            color: Appearance.colour.text
        }
    }

    ChangedFact {
        map: root.map
        keys: ["btPairable"]
    }
}
