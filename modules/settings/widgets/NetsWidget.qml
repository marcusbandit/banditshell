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
    property bool besideRoute: false
    property bool unrolled: false
    property string asking: ""

    readonly property int most: 6
    readonly property bool ready: Network.enabled && Network.available && Network.hardwareEnabled && !Hotspot.active
    readonly property var around: !root.ready ? [] : Network.networks.filter(n => !(root.besideRoute && n.connected && Network.carrier === "wifi")).map(n => ({
                net: n,
                bars: Network.bars(n)
            })).sort((a, b) => Number(!!b.net.connected) - Number(!!a.net.connected) || b.bars - a.bars || Number(!!b.net.known) - Number(!!a.net.known) || a.net.name.localeCompare(b.net.name)).map(entry => entry.net)
    readonly property var list: root.unrolled ? root.around : root.around.filter((n, i) => i < root.most || n.known || n.name === root.asking)
    readonly property int hiddenCount: root.around.length - root.list.length

    readonly property bool answered: root.asking !== "" && Network.networks.some(n => n.name === root.asking && n.connected)

    onAnsweredChanged: if (root.answered)
        root.asking = ""

    width: parent ? parent.width : 0

    Component.onCompleted: Network.setViewing(root, true)
    Component.onDestruction: {
        Network.setViewing(root, false);
        Network.setViewing(rescan, false);
    }

    function join(n: var): void {
        if (n.connected)
            return SettingsView.openPin("net", n.name, n.name);
        const refused = Network.failedName === n.name && Network.failureKind(Network.failedReason) === "password";
        if (n.known && !refused || !Network.secured(n)) {
            root.asking = "";
            return Network.join(n, "");
        }
        Network.clearFailure(n.name);
        root.asking = root.asking === n.name ? "" : n.name;
    }

    function stateOf(n: var): string {
        if (n.connected)
            return Network.captive ? "Connected, sign-in needed" : "Connected";
        if (Network.connectingName === n.name || Network.enrollingName === n.name)
            return "Connecting";
        if (Network.failedName === n.name)
            return Network.failureLabel();
        return n.known ? "Saved" : Network.secured(n) ? "" : "Open";
    }

    Connections {
        target: Network

        function onJoinFailed(name: string, kind: string): void {
            if (kind === "password")
                root.asking = name;
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: Network.enabled && Hotspot.active
        card: true
        interactive: false
        icon: "wifi_tethering"
        label: "Wi-Fi is running your hotspot"

        SettingsButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "Stop it"
            onClicked: SettingsState.set("hotspot", false)
        }
    }

    Item {
        width: root.width
        height: 56
        visible: root.ready

        StyledText {
            Accessible.role: Accessible.Heading
            Accessible.name: text
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            text: "Networks nearby"
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            SettingsTool {
                icon: "qr_code_scanner"
                tip: "scan a code"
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
                onClicked: {
                    Network.setViewing(root, false);
                    Network.setViewing(rescan, true);
                    lookAgain.restart();
                }

                Timer {
                    id: lookAgain

                    interval: 4000
                    onTriggered: {
                        Network.setViewing(root, true);
                        Network.setViewing(rescan, false);
                        SettingsView.drop(`${Network.networks.length} networks around`, "radar");
                    }
                }
            }
        }
    }

    SettingsRowFrame {
        width: root.width
        visible: root.ready && root.around.length === 0
        card: true
        interactive: false
        icon: "radar"
        label: Network.networks.length ? "No other networks" : "Looking for networks"
    }

    Column {
        width: root.width
        spacing: 2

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

                readonly property string name: net.modelData.name
                readonly property bool on: !!net.modelData.connected
                readonly property bool secured: Network.secured(net.modelData)
                readonly property bool failed: Network.failedName === net.name && !net.busy
                readonly property bool busy: Network.connectingName === net.name || Network.enrollingName === net.name
                readonly property bool asked: root.asking === net.name

                width: root.width
                card: true
                joinedAbove: net.index > 0
                joinedBelow: net.index < nets.count - 1 || root.hiddenCount > 0
                looseAbove: net.index > 0 && (nets.itemAt(net.index - 1)?.loose ?? false)
                looseBelow: net.index < nets.count - 1 && (nets.itemAt(net.index + 1)?.loose ?? false)
                label: net.name
                detail: root.stateOf(net.modelData)
                detailColour: net.failed ? Appearance.colour.alarm : Appearance.colour.textDim
                selected: net.asked || SettingsView.pin?.type === "net" && SettingsView.pin.id === net.name
                below: !net.asked ? null : Network.enterprise(net.modelData) ? signIn : secret
                onActivated: root.join(net.modelData)

                lead: Component {
                    Item {
                        width: Appearance.font.iconSize
                        height: Appearance.font.iconSize

                        SettingsBars {
                            anchors.centerIn: parent
                            lit: Network.bars(net.modelData)
                            colour: Appearance.colour.text
                        }
                    }
                }

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: net.secured && !net.modelData.known
                    name: "lock"
                    color: Appearance.colour.textDim
                }

                SettingsTool {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: net.on || net.modelData.known
                    Accessible.name: `${net.name}, details`
                    icon: "more_horiz"
                    tip: "details"
                    onClicked: SettingsView.openPin("net", net.name, net.name)
                }

                Component {
                    id: secret

                    Item {
                        id: asker

                        property string typed: ""
                        readonly property bool enough: asker.typed.length >= 8

                        width: parent.width
                        implicitHeight: line.height
                        Component.onCompleted: field.take()

                        function send(): void {
                            if (asker.enough && !net.busy)
                                Network.join(net.modelData, asker.typed);
                        }

                        MouseArea {
                            Accessible.ignored: true
                            anchors.fill: parent
                        }

                        Row {
                            id: line

                            spacing: Appearance.padding.small

                            SettingsSecret {
                                id: field

                                Accessible.name: `Password for ${net.name}`
                                boxWidth: asker.width - 38 - go.width - line.spacing
                                boxHeight: SettingsLook.control
                                text: asker.typed
                                alarm: net.failed
                                onEdited: text => asker.typed = text
                                onAccepted: asker.send()
                            }

                            SettingsButton {
                                id: go

                                anchors.verticalCenter: parent.verticalCenter
                                style: "accent"
                                text: net.busy ? "Joining" : "Join"
                                interactive: asker.enough && !net.busy
                                onClicked: asker.send()
                            }
                        }
                    }
                }

                Component {
                    id: signIn

                    IdentityField {
                        readonly property string kind: Network.signInKind(net.modelData)

                        placeholder: net.name
                        capsLock: Keymap.capsLock
                        onCapsAsked: Keymap.refresh()
                        methods: Network.signInMethods(kind)
                        refusal: Network.signInRefusal(kind)
                        domain: Network.knownServer(net.name)
                        busy: Network.enrollingName === net.name
                        checking: Network.enrollChecking
                        note: Network.enrollFailedName === net.name ? Network.enrollDetail || `Could not sign in: ${Network.enrollTrouble}.` : Network.checkedName === net.name ? Network.checkedNote : ""
                        noteIsTrouble: Network.enrollFailedName === net.name
                        noteWarns: Network.checkedName === net.name && Network.checkedState === "mismatch"
                        suggestion: Network.checkedName === net.name ? Network.checkedServer : Network.enrollFailedName === net.name ? Network.enrollServer : ""
                        fill: Network.checkedName === net.name ? Network.checkedFill : ""
                        readServer: text => Network.serverName(text)
                        schoolOf: (domain, identity) => Network.school(domain, identity)
                        innerOf: method => Network.innerMethods(method)
                        innerLabel: inner => Network.innerName(inner)
                        outerOf: (method, identity) => Network.outerIdentity(method, identity)
                        onAccepted: (form, password) => Network.joinEnterprise(net.name, kind, form, password)
                        onCheck: form => Network.checkServer(net.name, kind, form)
                        onCancelled: root.asking = ""
                    }
                }
            }
        }

        SettingsRowFrame {
            width: root.width
            visible: root.hiddenCount > 0
            card: true
            joinedAbove: true
            icon: "expand_more"
            label: `${root.hiddenCount} more`
            onActivated: root.unrolled = true
        }
    }
}
