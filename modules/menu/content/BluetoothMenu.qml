pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.controls

Column {
    id: root

    spacing: Appearance.padding.small

    property string opened: ""

    function toggleLayer(key: string): void {
        root.opened = root.opened === key ? "" : key;
    }

    property bool showing: false

    readonly property bool discovering: root.showing && root.opened === "pair"

    property bool startedScan: false

    onDiscoveringChanged: {
        if (root.discovering) {
            if (Bluetooth.discovering)
                return;
            root.startedScan = true;
            Bluetooth.setDiscovering(true);
        } else if (root.startedScan) {
            root.startedScan = false;
            Bluetooth.setDiscovering(false);
        }
    }

    onShowingChanged: {
        Bluetooth.setViewing(root, root.showing);
        if (!root.showing)
            root.opened = "";
    }

    Component.onCompleted: Bluetooth.setViewing(root, root.showing)

    Component.onDestruction: {
        Bluetooth.setViewing(root, false);
        if (root.startedScan)
            Bluetooth.setDiscovering(false);
    }

    component Choice: MenuRow {
        id: choice

        property bool on: false

        signal flipped

        onActivated: choice.flipped()

        Toggle {
            Accessible.name: choice.label
            checked: choice.on
            onToggled: choice.flipped()
        }
    }

    component Act: MenuRow {}

    component Fact: StyledText {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        leftPadding: Appearance.padding.normal
        topPadding: Appearance.padding.small
        bottomPadding: Appearance.padding.normal
        color: Appearance.colour.textFaint
        font.pixelSize: Appearance.font.size.small
    }

    MenuRow {
        id: adapterRow

        readonly property string focusGroup: "adapter"

        width: root.width
        icon: Bluetooth.statusIcon()
        label: "Bluetooth"
        hue: Appearance.hue.bluetooth
        lit: Bluetooth.enabled && Bluetooth.anyConnected
        iconLit: Bluetooth.enabled
        detail: !Bluetooth.available ? "no adapter" : !Bluetooth.enabled ? "off" : Bluetooth.anyConnected ? `${Bluetooth.connectedDevices.length} connected` : Bluetooth.discovering ? "scanning" : "none connected"
        interactive: Bluetooth.available
        onActivated: Bluetooth.setEnabled(!Bluetooth.enabled)

        Row {
            spacing: Appearance.padding.normal

            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                Accessible.name: "Bluetooth"
                checked: Bluetooth.enabled
                onToggled: Bluetooth.setEnabled(!Bluetooth.enabled)
            }

            Expander {
                anchors.verticalCenter: parent.verticalCenter

                visible: Bluetooth.enabled
                open: root.opened === "adapter"
                tip: "adapter settings"
                onToggled: root.toggleLayer("adapter")
            }
        }
    }

    MenuLayer {
        readonly property string focusGroup: "adapter"

        width: root.width
        open: root.opened === "adapter" && Bluetooth.enabled

        Choice {
            label: "Scan for devices"
            on: Bluetooth.discovering
            onFlipped: Bluetooth.setDiscovering(!Bluetooth.discovering)
        }

        Choice {
            label: "Visible to others"
            on: Bluetooth.discoverable
            onFlipped: Bluetooth.setDiscoverable(!Bluetooth.discoverable)
        }

        Choice {
            label: "Allow new pairings"
            on: Bluetooth.pairable
            onFlipped: Bluetooth.setPairable(!Bluetooth.pairable)
        }

        Fact {
            text: Bluetooth.adapterName ? `${Bluetooth.adapterName} · ${Bluetooth.adapterId}` : Bluetooth.adapterId
        }
    }

    BluetoothPrompt {
        width: root.width
    }

    Separator {
        width: parent.width
        visible: Bluetooth.enabled
    }

    Repeater {

        model: Bluetooth.enabled ? Bluetooth.known : []

        delegate: Column {
            id: entry

            required property var modelData

            readonly property bool known: entry.modelData.paired || entry.modelData.bonded
            readonly property bool showing: root.opened === entry.modelData.address

            readonly property string focusGroup: "devices"

            width: root.width
            spacing: 0

            MenuRow {
                width: entry.width
                icon: Bluetooth.icon(entry.modelData)
                label: entry.modelData.name || entry.modelData.address
                detail: Bluetooth.stateLabel(entry.modelData)
                selected: entry.modelData.connected
                hue: Appearance.hue.bluetooth
                lit: entry.modelData.connected

                onActivated: Bluetooth.toggleDevice(entry.modelData)

                Expander {
                    open: entry.showing
                    tip: "more"
                    onToggled: root.toggleLayer(entry.modelData.address)
                }
            }

            MenuLayer {
                width: entry.width
                open: entry.showing

                Choice {
                    label: "Connect on its own"
                    detail: entry.modelData.trusted ? "" : "asks every time"
                    on: entry.modelData.trusted
                    onFlipped: Bluetooth.setTrusted(entry.modelData, !entry.modelData.trusted)
                }

                Choice {
                    visible: Bluetooth.canWake(entry.modelData)
                    label: "Wake from sleep"
                    on: entry.modelData.wakeAllowed
                    onFlipped: Bluetooth.setWakeAllowed(entry.modelData, !entry.modelData.wakeAllowed)
                }

                Choice {
                    label: "Block it"
                    detail: entry.modelData.blocked ? "refuses connections" : ""
                    on: entry.modelData.blocked
                    onFlipped: Bluetooth.setBlocked(entry.modelData, !entry.modelData.blocked)
                }

                ForgetRow {
                    onConfirmed: {
                        root.opened = "";
                        Bluetooth.forget(entry.modelData);
                    }
                }

                Fact {
                    text: entry.modelData.address
                }
            }
        }
    }

    StyledText {
        visible: Bluetooth.enabled && !Bluetooth.known.length
        leftPadding: Appearance.padding.normal
        text: "nothing paired yet"
        color: Appearance.colour.textFaint
        font.pixelSize: Appearance.font.size.small
    }

    MenuRow {
        readonly property string focusGroup: "pair"

        width: root.width
        visible: Bluetooth.enabled
        icon: "add"
        label: "Pair new device"
        detail: root.opened !== "pair" ? "" : Bluetooth.strangers.length ? `${Bluetooth.strangers.length} nearby` : "looking"
        onActivated: root.toggleLayer("pair")

        Item {
            implicitWidth: Math.max(Appearance.sizes.minTarget, Appearance.font.iconSize + Appearance.padding.small * 2)
            implicitHeight: implicitWidth

            Icon {
                anchors.centerIn: parent
                name: "expand_more"
                color: root.opened === "pair" ? Appearance.colour.text : Appearance.colour.textFaint
                rotation: chevronTurn.value

                Follow {
                    id: chevronTurn

                    target: root.opened === "pair" ? 180 : 0
                    speed: Appearance.animation.revealSpeed
                    startsAtTarget: true
                }
            }
        }
    }

    MenuLayer {
        id: pairLayer

        readonly property string focusGroup: "pair"

        width: root.width
        open: root.opened === "pair"

        Repeater {
            model: Bluetooth.strangers

            delegate: MenuRow {
                required property var modelData

                icon: Bluetooth.icon(modelData)
                label: modelData.name || modelData.address
                detail: Bluetooth.stateLabel(modelData)

                onActivated: modelData.pairing ? Bluetooth.cancelPair(modelData) : Bluetooth.toggleDevice(modelData)
            }
        }

        Fact {
            visible: !Bluetooth.strangers.length
            leftPadding: Appearance.padding.normal * 2 + Appearance.font.iconSize - pairLayer.indent
            text: "put the device in pairing mode"
        }
    }

    StyledText {
        visible: !Bluetooth.available
        text: "no bluetooth adapter on this machine"
        color: Appearance.colour.textFaint
        font.pixelSize: Appearance.font.size.small
    }
}
