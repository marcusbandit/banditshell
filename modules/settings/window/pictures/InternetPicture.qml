pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.internet

Item {
    id: root

    required property ScreenMap map
    property string shown: ""

    readonly property bool radio: !SettingsState.wifiBlocked && SettingsState.v("wifi") && !root.sharing
    readonly property bool sharing: !!SettingsState.v("hotspot")
    readonly property bool wired: Network.carrier === "wired"
    readonly property bool checked: SettingsState.v("netCheck")
    readonly property bool stuck: Network.linked && Network.reachLabel() !== ""
    readonly property real stop: Math.max(40, root.map.unit * 17)
    readonly property real midX: Math.max(root.stop, root.map.across * 0.09)
    readonly property real midY: root.map.down / 2
    readonly property real globeX: root.map.across - root.midX
    readonly property var joined: root.radio ? Network.active : null
    readonly property var others: !root.radio ? [] : Network.networks.filter(n => !n.connected).map(n => ({
                net: n,
                bars: Network.bars(n)
            })).sort((a, b) => b.bars - a.bars || a.net.name.localeCompare(b.net.name)).slice(0, !root.map.named ? 1 : root.map.down < 240 ? 2 : 4)

    property int wave: 0

    function ringAt(bars: int): int {
        return 4 - Math.max(1, Math.min(4, bars));
    }

    function wide(ring: int): real {
        return root.map.across * (0.2 + 0.135 * ring);
    }

    function tall(ring: int): real {
        return root.map.down * (0.42 + 0.1 * ring);
    }

    Timer {
        interval: 420
        repeat: true
        running: root.radio && SettingsState.v("keepFresh") && !Appearance.lessMotion
        onTriggered: root.wave = (root.wave + 1) % 6
    }

    Repeater {
        model: 4

        delegate: Shape {
            id: ring

            required property int index

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: !root.radio ? 0.12 : SettingsState.v("keepFresh") && root.wave === ring.index ? 1 : 0.42

            ShapePath {
                fillColor: "transparent"
                strokeColor: Appearance.colour.textDim
                strokeWidth: 2
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.midX
                    centerY: root.midY
                    radiusX: root.wide(ring.index)
                    radiusY: root.tall(ring.index)
                    startAngle: -48
                    sweepAngle: 96
                }
            }
        }
    }

    Repeater {
        model: root.others

        delegate: MapFact {
            id: other

            required property var modelData
            required property int index

            readonly property int ring: root.ringAt(other.modelData.bars)
            readonly property real off: root.map.down * [-0.33, 0.33, -0.17, 0.17][other.index]

            x: Math.min(root.map.across - width - root.map.gap, root.midX + root.wide(other.ring) * Math.sqrt(1 - Math.pow(other.off / root.tall(other.ring), 2)) - height / 2)
            y: root.midY + other.off - height / 2
            icon: other.modelData.net.known ? "bookmark" : Network.secured(other.modelData.net) ? "lock" : "wifi"
            text: other.modelData.net.name
            hue: SettingsLook.pane
            room: root.map.named ? root.map.across * 0.24 : 44
            color: SettingsLook.pane
            stroke: SettingsLook.line
            strokeWidth: 1
        }
    }

    RouteLink {
        x: root.midX + root.stop / 2 + root.map.gap
        y: root.midY - height / 2
        width: (via.visible ? via.x : root.globeX - root.stop / 2) - root.map.gap - x
        whole: Network.linked
        moving: !Network.linked && !!Network.connectingName
        strength: root.wired ? 4 : Network.bars(Network.active)
        visible: Network.linked || moving
    }

    RouteLink {
        x: via.x + via.width + root.map.gap
        y: root.midY - height / 2
        width: root.globeX - root.stop / 2 - root.map.gap - x
        whole: Network.linked && !root.stuck
        broken: root.stuck
        visible: via.visible
    }

    MapFact {
        id: via

        visible: Network.linked && (!!root.joined || root.wired)
        x: root.wired ? (root.map.across - width) / 2 : Math.max(root.midX + root.stop, Math.min(root.globeX - root.stop * 1.6 - width, root.midX + root.wide(root.ringAt(Network.bars(root.joined))) - height))
        y: root.midY - height / 2
        icon: root.wired ? "lan" : SettingsState.v("autoJoin") ? "autorenew" : "wifi"
        text: root.wired ? "Ethernet" : root.joined?.name ?? ""
        loud: true
        room: root.map.across * 0.36
    }

    RouteStop {
        centre: root.midX
        y: root.midY - height / 2
        size: root.stop
        icon: root.sharing ? "wifi_tethering" : !root.radio && !root.wired ? "wifi_off" : "computer"
        on: Network.linked || root.sharing
    }

    RouteStop {
        centre: root.globeX
        y: root.midY - height / 2
        size: root.stop
        icon: root.stuck ? Network.captive ? "login" : "cloud_off" : !Network.linked ? "public_off" : "public"
        on: Network.linked && !root.stuck
    }

    SquircleRect {
        x: root.globeX + root.stop * 0.2
        y: root.midY + root.stop * 0.12
        width: root.stop * 0.42
        height: width
        pill: "object"
        visible: Network.linked && root.checked && Network.online
        color: Appearance.colour.surfaceSolid

        Icon {
            anchors.centerIn: parent
            name: "check"
            size: parent.width * 0.7
            color: Appearance.colour.text
        }
    }

    Column {
        x: root.map.gap * 1.5
        y: root.map.down - height - root.map.gap * 1.5
        spacing: root.map.gap * 0.6

        MapFact {
            visible: root.sharing || ["hotspotName", "hotspotPass", "hotspotBand"].includes(root.map.recent)
            icon: "wifi_tethering"
            text: `${SettingsState.v("hotspotName")}, ${SettingsState.v("hotspotBand")}`
            on: root.sharing
            color: SettingsLook.pane
            room: root.map.across * 0.4
        }

        MapFact {
            visible: SettingsState.v("wired") && Network.wiredAvailable && !root.wired
            icon: "lan"
            text: "Unplugged"
            on: false
            color: SettingsLook.pane
            room: root.map.named ? root.map.across * 0.3 : 44
        }
    }

    MapFact {
        x: root.map.across - width - root.map.gap * 1.5
        y: root.map.down - height - root.map.gap * 1.5
        visible: SettingsState.vpnOn !== ""
        icon: "vpn_lock"
        text: SettingsState.vpnOn
        color: SettingsLook.pane
        room: root.map.named ? root.map.across * 0.34 : 44
    }

    ChangedFact {
        map: root.map
        keys: ["portalUri", "wiredAuto", "autoJoin", "netCheck", "keepFresh"]
    }
}
