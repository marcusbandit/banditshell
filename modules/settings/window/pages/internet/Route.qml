pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window

PagePane {
    id: root

    readonly property bool wired: Network.carrier === "wired"
    readonly property bool joined: Network.linked
    readonly property bool joining: !root.joined && (!!Network.connectingName || Network.wiredConnecting)
    readonly property bool checked: root.joined && Network.checking
    readonly property bool online: root.checked && Network.online
    readonly property bool stuck: root.checked && Network.reachLabel() !== ""
    readonly property int bars: Network.bars(Network.active)
    readonly property string middle: root.wired ? "Ethernet" : root.joined ? Network.activeName : root.joining ? Network.connectingName || "Ethernet" : Network.enabled ? "Not connected" : "Wi-Fi is off"
    readonly property string quality: root.wired ? "Connected" : root.joined ? `${["Very weak", "Weak", "Fair", "Good", "Strong"][root.bars]}, ${Math.round(Network.activeStrength)}%` : root.joining ? "Connecting" : ""
    readonly property string reach: !root.joined ? "" : !root.checked ? "Not checked" : Network.captive ? "Sign-in needed" : root.stuck ? "No response" : root.online ? "Online" : "Checking"
    readonly property real station: Math.min(76, root.width * 0.14)
    readonly property real third: (root.width - root.pad * 2) / 3

    Item {
        id: line

        width: parent.width
        height: root.station + words.height + Appearance.padding.normal

        RouteLink {
            x: root.third / 2 + root.station / 2 + Appearance.padding.small
            y: (root.station - height) / 2
            width: root.third - root.station - Appearance.padding.small * 2
            whole: root.joined
            moving: root.joining
            strength: root.wired ? 4 : root.bars
        }

        RouteLink {
            x: root.third * 1.5 + root.station / 2 + Appearance.padding.small
            y: (root.station - height) / 2
            width: root.third - root.station - Appearance.padding.small * 2
            whole: root.online
            broken: root.stuck
            moving: root.checked && !root.online && !root.stuck
        }

        RouteStop {
            centre: root.third / 2
            size: root.station
            icon: "computer"
            on: true
        }

        RouteStop {
            centre: root.third * 1.5
            size: root.station
            icon: root.wired ? "lan" : Network.enabled ? "" : "wifi_off"
            bars: root.joined ? root.bars : 0
            on: root.joined
        }

        RouteStop {
            centre: root.third * 2.5
            size: root.station
            icon: Network.captive && root.stuck ? "login" : root.stuck ? "cloud_off" : "public"
            on: root.online
        }

        Row {
            id: words

            y: root.station + Appearance.padding.normal

            RouteWords {
                width: root.third
                name: "Computer"
                state: root.joined ? Network.carrierAddress : ""
            }

            RouteWords {
                width: root.third
                name: root.middle
                state: root.quality
            }

            RouteWords {
                width: root.third
                name: "Internet"
                state: root.reach
                alarm: root.stuck
            }
        }
    }

    Grid {
        id: acts

        readonly property int count: visibleChildren.length
        readonly property int across: Math.max(1, root.width < 640 ? Math.min(2, acts.count) : acts.count)
        readonly property real cell: Math.min(170, (parent.width - (acts.across - 1) * acts.spacing) / acts.across)

        x: (parent.width - width) / 2
        y: line.height + Appearance.padding.card
        columns: acts.across
        spacing: Appearance.padding.small
        visible: root.joined
        height: visible ? implicitHeight : 0

        SettingsButton {
            width: acts.cell
            visible: root.stuck && Network.captive
            style: "accent"
            icon: "login"
            text: "Sign in"
            onClicked: Network.openPortal()
        }

        SettingsButton {
            width: acts.cell
            visible: root.checked && !Network.captive
            icon: "refresh"
            text: "Check now"
            onClicked: Network.checkNow()
        }

        SettingsButton {
            width: acts.cell
            visible: Network.carrierAddress !== ""
            icon: "content_copy"
            text: "Copy IP"
            onClicked: {
                System.copyText(Network.carrierAddress);
                SettingsView.drop("address copied", "content_copy");
            }
        }

        SettingsButton {
            width: acts.cell
            visible: !root.wired && Network.connected
            icon: "qr_code"
            text: "Share"
            onClicked: SettingsView.openPin("net", Network.activeName, Network.activeName)
        }

        SettingsButton {
            width: acts.cell
            visible: !root.wired && Network.connected
            icon: "link_off"
            text: "Disconnect"
            onClicked: Network.active?.disconnect()
        }
    }

    component RouteWords: Column {
        id: said

        property string name: ""
        property string state: ""
        property bool alarm: false

        StyledText {
            x: Appearance.padding.small
            width: parent.width - x * 2
            horizontalAlignment: Text.AlignHCenter
            text: said.name
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            height: Appearance.font.line.small
            horizontalAlignment: Text.AlignHCenter
            text: said.state
            color: said.alarm ? Appearance.colour.alarm : Appearance.colour.textDim
            elide: Text.ElideRight
        }
    }
}
