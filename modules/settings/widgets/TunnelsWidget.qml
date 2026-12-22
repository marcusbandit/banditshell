pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import qs.modules.settings

Column {
    id: root

    property var row: ({})

    readonly property var list: Tunnels.list

    width: parent ? parent.width : 0
    spacing: 2

    Connections {
        target: Tunnels

        function onImported(name: string): void {
            pathField.clear();
            SettingsView.drop(name ? `${name} added` : "tunnel added", "upload_file");
        }
    }

    FileChooser {
        id: chooser

        onPicked: path => Tunnels.importFile(path)
    }

    Repeater {
        id: tunnels

        model: ScriptModel {
            values: root.list
            objectProp: "uuid"
        }

        delegate: SettingsRowFrame {
            id: tunnel

            required property var modelData
            required property int index

            width: root.width
            card: true
            joinedAbove: tunnel.index > 0
            joinedBelow: true
            looseAbove: tunnel.index > 0 && (tunnels.itemAt(tunnel.index - 1)?.loose ?? false)
            looseBelow: tunnel.index < tunnels.count - 1 ? (tunnels.itemAt(tunnel.index + 1)?.loose ?? false) : adder.loose
            icon: "vpn_lock"
            label: tunnel.modelData.name
            detail: tunnel.modelData.busy ? (tunnel.modelData.on ? "connecting" : "disconnecting") : tunnel.modelData.trouble || ({ wireguard: "WireGuard", vpn: "VPN" })[tunnel.modelData.kind] || tunnel.modelData.kind
            detailColour: tunnel.modelData.trouble && !tunnel.modelData.busy ? Appearance.colour.alarm : Appearance.colour.textFaint
            interactive: !tunnel.modelData.busy
            onActivated: Tunnels.set(tunnel.modelData, !tunnel.modelData.on)

            Toggle {
                Accessible.name: tunnel.label
                anchors.verticalCenter: parent.verticalCenter
                checked: !!tunnel.modelData.on
                enabled: !tunnel.modelData.busy
                onToggled: Tunnels.set(tunnel.modelData, !tunnel.modelData.on)
            }
        }
    }

    SettingsRowFrame {
        id: adder

        width: root.width
        card: true
        joinedAbove: tunnels.count > 0
        looseAbove: tunnels.itemAt(tunnels.count - 1)?.loose ?? false
        interactive: false
        icon: "add"
        label: "Add a tunnel"
        detail: Tunnels.importTrouble || "WireGuard .conf or OpenVPN .ovpn"
        detailColour: Tunnels.importTrouble ? Appearance.colour.alarm : Appearance.colour.textFaint

        SettingsField {
            id: pathField

            Accessible.name: "File path"

            anchors.verticalCenter: parent.verticalCenter
            visible: !chooser.available
            placeholder: "File path"
            mono: true
            enabled: !Tunnels.importing
        }

        SettingsButton {
            anchors.verticalCenter: parent.verticalCenter
            text: Tunnels.importing ? "Adding" : chooser.available ? "Choose file" : "Add"
            interactive: !Tunnels.importing && !chooser.running
            onClicked: chooser.available ? chooser.open("Add a tunnel", "*.conf *.ovpn") : Tunnels.importFile(pathField.draft)
        }
    }
}
