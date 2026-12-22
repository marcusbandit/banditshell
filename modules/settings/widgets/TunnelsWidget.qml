pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.settings

Column {
    id: root

    property var row: ({})

    readonly property var list: Tunnels.list

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    Connections {
        target: Tunnels

        function onImported(name: string): void {
            pathField.clear();
            SettingsView.drop(name ? `${name} imported` : "tunnel imported", "upload_file");
        }
    }

    SettingsRowFrame {
        id: empty

        width: root.width
        visible: root.list.length === 0
        card: true
        joinedBelow: true
        looseBelow: adder.loose
        interactive: false
        icon: "vpn_lock"
        label: SettingsState.networkMissing ? "Tunnels need NetworkManager" : "No tunnels yet"
        detail: SettingsState.networkMissing ? "it is not running here" : "import one below"
        onPointed: SettingsView.hovered = root.row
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
            detail: tunnel.modelData.busy ? (tunnel.modelData.on ? "connecting" : "disconnecting") : tunnel.modelData.trouble || tunnel.modelData.kind
            detailColour: tunnel.modelData.trouble && !tunnel.modelData.busy ? Appearance.colour.alarm : Appearance.colour.textFaint
            interactive: !tunnel.modelData.busy
            onActivated: Tunnels.set(tunnel.modelData, !tunnel.modelData.on)
            onPointed: SettingsView.hovered = root.row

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
        joinedAbove: tunnels.count > 0 || empty.visible
        looseAbove: tunnels.count > 0 ? (tunnels.itemAt(tunnels.count - 1)?.loose ?? false) : empty.loose
        interactive: false
        icon: "upload_file"
        label: "Add a tunnel"
        detail: Tunnels.importTrouble || ".conf or .ovpn"
        detailColour: Tunnels.importTrouble ? Appearance.colour.alarm : Appearance.colour.textFaint
        onPointed: SettingsView.hovered = root.row

        SettingsField {
            id: pathField

            Accessible.name: "File path"

            anchors.verticalCenter: parent.verticalCenter
            placeholder: "file path"
            mono: true
            enabled: !Tunnels.importing
        }

        Button {
            anchors.verticalCenter: parent.verticalCenter
            size: 0
            text: Tunnels.importing ? "Importing" : "Import"
            interactive: !Tunnels.importing
            onClicked: Tunnels.importFile(pathField.draft)
        }
    }
}
