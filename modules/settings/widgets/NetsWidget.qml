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

    property bool unrolled: false
    readonly property int hiddenCount: root.around.length - root.list.length

    readonly property int most: 6
    readonly property var around: Network.enabled && !Hotspot.active ? Network.networks : []
    readonly property var list: root.unrolled ? root.around : root.around.filter((n, i) => i < root.most || n.connected || n.known)

    width: parent ? parent.width : 0
    spacing: Appearance.stroke.line

    Component.onCompleted: Network.setViewing(root, true)
    Component.onDestruction: {
        Network.setViewing(root, false);
        Network.setViewing(rescan, false);
    }

    SettingsRowFrame {
        width: root.width
        visible: !Network.enabled
        card: true
        interactive: false
        label: "Wi-Fi is off"
        detail: "ethernet still works"
        onPointed: SettingsView.hovered = root.row
    }

    SettingsRowFrame {
        width: root.width
        visible: Network.enabled && Hotspot.active
        card: true
        interactive: false
        icon: "wifi_tethering"
        label: "Wi-Fi is running your hotspot"
        detail: "it joins networks again once the hotspot is off"
        onPointed: SettingsView.hovered = root.row

        SettingsButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "Stop it"
            onClicked: SettingsState.set("hotspot", false)
        }
    }

    Item {
        width: root.width
        height: tools.height
        visible: Network.enabled && !Hotspot.active

        Row {
            id: tools

            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.normal

            SettingsTool {
                icon: "qr_code_scanner"
                tip: "Scan a code"
                on: SettingsView.pin?.type === "scan"
                onClicked: SettingsView.openPin("scan", "scan", "Scan a code")
            }

            SettingsTool {
                icon: "add"
                tip: "join a hidden network"
                on: SettingsView.pin?.type === "net" && SettingsView.pin.id === ""
                onClicked: SettingsView.openPin("net", "", "Hidden network")
            }

            SettingsTool {
                id: rescan

                icon: "refresh"
                tip: "look again"
                on: Network.scanning
                onClicked: {
                    Network.setViewing(rescan, true);
                    lookAgain.restart();
                }

                Timer {
                    id: lookAgain

                    interval: 4000
                    onTriggered: {
                        Network.setViewing(rescan, false);
                        SettingsView.drop(`${Network.networks.length} networks around`, "radar");
                    }
                }
            }
        }
    }

    Repeater {
        id: nets

        model: ScriptModel {
            values: root.list
            objectProp: "name"
        }

        delegate: SettingsRowFrame {
            id: net

            required property var modelData
            required property int index

            readonly property bool on: !!net.modelData.connected
            readonly property bool secured: Network.secured(net.modelData)

            width: root.width
            card: true
            joinedAbove: net.index > 0
            joinedBelow: net.index < nets.count - 1 || root.hiddenCount > 0
            looseAbove: net.index > 0 && (nets.itemAt(net.index - 1)?.loose ?? false)
            looseBelow: net.index < nets.count - 1 && (nets.itemAt(net.index + 1)?.loose ?? false)
            label: net.modelData.name
            detail: net.on ? (Network.captive ? "connected · sign in" : "connected") : net.modelData.known ? "saved" : net.secured ? "" : "open"
            selected: SettingsView.pin?.type === "net" && SettingsView.pin.id === net.modelData.name
            onActivated: SettingsView.openPin("net", net.modelData.name, net.modelData.name)
            onPointed: SettingsView.hovered = root.row
            lead: Component {
                Item {
                    width: Appearance.font.iconSize
                    height: Appearance.font.iconSize

                    SettingsBars {
                        anchors.centerIn: parent
                        lit: Network.bars(net.modelData)
                        colour: net.on || net.selected ? Appearance.colour.text : Appearance.colour.textDim
                    }
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: net.secured
                name: "lock"
                color: Appearance.colour.textDim
            }

            SquircleRect {
                anchors.verticalCenter: parent.verticalCenter
                visible: net.on
                width: 6
                height: 6
                pill: "object"
                color: Appearance.colour.chosen
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.hiddenCount > 0
        card: true
        joinedAbove: true
        label: `${root.hiddenCount} more`
        onActivated: root.unrolled = true

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "expand_more"
            color: Appearance.colour.textDim
        }
    }
}
