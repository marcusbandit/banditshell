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
    property bool adding: false

    readonly property var mine: Bluetooth.enabled ? Bluetooth.devices.filter(d => d.paired || d.bonded || d.connected || d.blocked) : []
    readonly property var others: Bluetooth.enabled && root.adding ? Bluetooth.strangers.filter(d => !d.connected && !d.blocked) : []
    readonly property int columns: root.width >= 640 ? 2 : 1
    readonly property real cell: (root.width - (root.columns - 1) * Appearance.padding.small) / root.columns

    width: parent ? parent.width : 0
    spacing: Appearance.padding.small

    property bool started: false

    function nameOf(d: var): string {
        return d.name || d.deviceName || d.address;
    }

    function discover(): void {
        const wanted = root.adding && Bluetooth.enabled;
        if (wanted && !Bluetooth.discovering) {
            Bluetooth.setDiscovering(true);
            root.started = true;
        } else if (!wanted && root.started) {
            Bluetooth.setDiscovering(false);
            root.started = false;
        }
    }

    onAddingChanged: root.discover()
    Component.onCompleted: Bluetooth.setViewing(root, true)
    Component.onDestruction: {
        Bluetooth.setViewing(root, false);
        if (root.started)
            Bluetooth.setDiscovering(false);
    }

    Connections {
        target: Bluetooth

        function onEnabledChanged(): void {
            root.discover();
        }
    }

    SquircleRect {
        id: asking

        readonly property var ask: Bluetooth.question
        readonly property var code: Bluetooth.displayed
        readonly property string digits: asking.ask?.code || asking.code?.code || ""
        property string typed: ""

        function agree(): void {
            asking.typed = answer.draft;
            if (Bluetooth.answer(true, asking.typed))
                answer.clear();
        }

        Accessible.role: Accessible.Dialog
        Accessible.name: asking.ask?.title ?? asking.code?.title ?? ""
        width: root.width
        height: body.implicitHeight + 40
        visible: !!asking.ask || !!asking.code
        radius: Appearance.rounding.normal
        color: Appearance.colour.fillStrong
        rim: 1

        onAskChanged: {
            asking.typed = "";
            if (asking.ask?.field)
                answer.take();
        }

        Column {
            id: body

            x: 20
            y: 20
            width: parent.width - 40
            spacing: Appearance.padding.normal

            StyledText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: asking.ask?.title ?? asking.code?.title ?? ""
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }

            StyledText {
                width: parent.width
                visible: asking.digits !== ""
                horizontalAlignment: Text.AlignHCenter
                text: asking.digits
                font.pixelSize: Appearance.font.size.large
                font.weight: Font.Bold
                font.letterSpacing: 8
            }

            StyledText {
                width: parent.width
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                text: asking.ask?.detail ?? asking.code?.detail ?? ""
                color: Appearance.colour.textDim
                wrapMode: Text.WordWrap
            }

            SettingsField {
                id: answer

                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(240, parent.width)
                height: SettingsLook.control
                visible: !!asking.ask?.field
                placeholder: asking.ask?.field === "PIN" ? "PIN" : "Code"
                text: asking.typed
                onCommitted: text => asking.typed = text
                onAccepted: asking.agree()
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !!asking.ask
                spacing: Appearance.padding.small

                SettingsButton {
                    text: asking.ask?.no ?? ""
                    onClicked: Bluetooth.answer(false, "")
                }

                SettingsButton {
                    style: "accent"
                    text: asking.ask?.yes ?? ""
                    onClicked: asking.agree()
                }
            }
        }
    }

    Column {
        width: root.width
        visible: Bluetooth.enabled
        spacing: 2

        SettingsRowFrame {
            width: root.width
            card: true
            joinedBelow: root.adding
            minHeight: SettingsLook.row
            label: root.adding ? root.others.length ? "Devices nearby" : "Looking for devices" : "Add a device"
            onActivated: root.adding = !root.adding

            lead: Component {
                SettingsPlate {
                    icon: root.adding ? "radar" : "add"
                    on: !root.adding
                }
            }

            SettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                style: root.adding ? "plate" : "accent"
                text: root.adding ? "Done" : "Add"
                onClicked: root.adding = !root.adding
            }
        }

        Repeater {
            id: found

            model: ScriptModel {
                values: root.others
                objectProp: "address"
            }

            delegate: SettingsRowFrame {
                id: other

                required property var modelData
                required property int index

                readonly property string says: Bluetooth.stateLabel(other.modelData)
                readonly property bool busy: !!other.modelData.pairing || other.says === "connecting"

                width: root.width
                card: true
                joinedAbove: true
                joinedBelow: other.index < found.count - 1
                icon: Bluetooth.icon(other.modelData)
                iconColour: Appearance.colour.text
                iconFill: 1
                label: root.nameOf(other.modelData)
                detail: other.busy ? "Pairing" : Bluetooth.failures[other.modelData.address] ?? ""
                detailColour: other.busy ? Appearance.colour.textDim : Appearance.colour.alarm
                onActivated: if (!other.busy)
                    Bluetooth.toggleDevice(other.modelData)

                SettingsButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: other.busy ? "Cancel" : "Pair"
                    onClicked: other.busy ? Bluetooth.cancelPair(other.modelData) : Bluetooth.toggleDevice(other.modelData)
                }
            }
        }
    }

    Grid {
        width: root.width
        columns: root.columns
        spacing: Appearance.padding.small

        Repeater {
            model: ScriptModel {
                values: root.mine
                objectProp: "address"
            }

            delegate: SquircleRect {
                id: card

                required property var modelData

                readonly property string name: root.nameOf(card.modelData)
                readonly property string failure: Bluetooth.failures[card.modelData.address] ?? ""
                readonly property bool on: !!card.modelData.connected
                readonly property bool blocked: !!card.modelData.blocked
                readonly property bool busy: ["connecting", "disconnecting", "pairing"].includes(Bluetooth.stateLabel(card.modelData))
                readonly property string says: card.failure || (card.busy ? Bluetooth.stateLabel(card.modelData) : card.blocked ? "blocked" : card.on ? card.modelData.batteryAvailable ? `${Math.round(card.modelData.battery * 100)}% battery` : "connected" : "not connected")

                function turn(): void {
                    if (card.blocked)
                        SettingsView.openPin("dev", card.modelData.address, card.name);
                    else if (!card.busy)
                        Bluetooth.toggleDevice(card.modelData);
                }

                Accessible.role: Accessible.Button
                Accessible.name: card.name
                Accessible.description: card.says
                Accessible.checkable: true
                Accessible.checked: card.on
                Accessible.onPressAction: card.turn()
                Accessible.onToggleAction: card.turn()

                width: root.cell
                height: 96
                radius: Appearance.rounding.normal
                color: pointer.pressed ? Appearance.colour.fillStronger : pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                rim: 0.7

                MouseArea {
                    id: pointer

                    Accessible.ignored: true
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.turn()
                }

                DeviceOrb {
                    id: orb

                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    device: card.modelData
                    busy: card.busy
                    opacity: card.blocked ? Appearance.opacity.disabled : 1
                }

                Column {
                    x: orb.x + orb.width + 20
                    width: more.x - x - Appearance.padding.small
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        text: card.name
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Accessible.ignored: true
                        width: parent.width
                        text: card.says.charAt(0).toUpperCase() + card.says.slice(1)
                        color: card.failure || orb.low ? Appearance.colour.alarm : Appearance.colour.textDim
                        elide: Text.ElideRight
                    }
                }

                SettingsTool {
                    id: more

                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    Accessible.name: `${card.name}, details`
                    icon: "more_horiz"
                    tip: "details"
                    onClicked: SettingsView.openPin("dev", card.modelData.address, card.name)
                }
            }
        }
    }
}
