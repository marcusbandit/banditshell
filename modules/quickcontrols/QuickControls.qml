pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.menu.content
import "quick-switches.js" as Switches
import "../../services/quick-set.js" as Quick

Item {
    id: root

    required property real border

    property bool edgeless: false

    property bool hushed: false

    property bool shownOff: false

    readonly property real grab: Config.values.control.touchEdges ? Math.max(root.border, Appearance.sizes.minTarget) : root.border

    readonly property real step: Config.values.volume.step

    readonly property real gap: Appearance.padding.small

    readonly property real sectionGap: Appearance.padding.large

    readonly property bool hasNetwork: Network.available || Network.wiredAvailable
    readonly property bool hasBluetooth: Bluetooth.available
    readonly property bool hasSound: !!Audio.sink
    readonly property bool hasPower: PowerProfile.available && PowerProfile.choices.length > 1 || Battery.available

    readonly property var missing: Object.entries({
        network: root.hasNetwork,
        bluetooth: root.hasBluetooth,
        sound: root.hasSound,
        power: root.hasPower,
        microphone: !!Audio.source,
        record: ScreenRecorder.enabled && ScreenRecorder.ready,
        vpn: Tunnels.list.length > 0,
        volume: root.hasSound,
        brightness: Display.brightnessReady
    }).filter(e => !e[1]).map(e => e[0])

    Binding {
        target: QuickSet
        property: "missing"
        value: root.missing
        restoreMode: Binding.RestoreNone
    }

    readonly property var shown: QuickSet.shown

    readonly property var places: Object.assign({}, Quick.slots(root.shown.tiles, 2, root.contentWidth, network.implicitHeight, root.gap, root.gap), Quick.slots(root.shown.switches, 2, root.contentWidth, quiet.implicitHeight, root.gap, 0), Quick.slots(root.shown.levels, 1, root.contentWidth, volume.implicitHeight, 0, root.gap))

    readonly property bool slidersFirst: Config.values.quick.sliders === "top"

    readonly property var sections: {
        const heights = [Quick.tall(root.shown.tiles.length, 2, network.implicitHeight, root.gap), Quick.tall(root.shown.switches.length, 2, quiet.implicitHeight, 0)];
        const levels = Quick.tall(root.shown.levels.length, 1, volume.implicitHeight, root.gap);
        const stack = Quick.stack(root.slidersFirst ? [levels].concat(heights) : heights.concat([levels]), root.sectionGap);
        return {
            tiles: stack.tops[root.slidersFirst ? 1 : 0],
            switches: stack.tops[root.slidersFirst ? 2 : 1],
            levels: stack.tops[root.slidersFirst ? 0 : 2],
            total: stack.total
        };
    }

    function widest(of: var): real {
        const here = root.shown.tiles.concat(root.shown.switches);
        return Math.max(0, ...of.filter(control => here.includes(control.key)).map(control => control.implicitWidth));
    }

    readonly property real tileNeed: root.widest([network, bluetooth, sound, power])

    readonly property real switchNeed: root.widest([quiet, awake, microphone, dark, record, vpn])

    readonly property real contentWidth: Math.max(Appearance.sizes.menuWidth - Appearance.padding.large * 2, root.tileNeed * 2 + root.gap, root.switchNeed * 2 + root.gap)

    readonly property real panelWidth: root.contentWidth + Appearance.padding.large * 2

    readonly property real panelHeight: root.contentHeight + Appearance.padding.large * 2

    readonly property real mainHeight: main.implicitHeight

    readonly property real pageRoom: Math.max(Appearance.sizes.rowHeight * 4, Math.min(Appearance.sizes.menuMaxHeight, root.height - Appearance.padding.large * 4) - Appearance.padding.large * 2)

    readonly property real pageHeight: Math.min(root.pageRoom, header.height + root.sectionGap + (pageBody.item?.implicitHeight ?? pageBody.item?.height ?? 0))

    readonly property real contentHeight: Math.round(root.mainHeight + (root.pageHeight - root.mainHeight) * paging.value)

    readonly property real panelY: {
        const rest = (root.height - root.panelHeight) / 2;
        return Math.max(Appearance.padding.large, Math.min(rest, root.height - root.panelHeight - Appearance.padding.large));
    }

    property string page: ""

    property string shownPage: ""

    onPageChanged: if (root.page !== "")
        root.shownPage = root.page

    readonly property var pages: ({
            network: {
                title: "Network",
                body: networkPage
            },
            bluetooth: {
                title: "Bluetooth",
                body: bluetoothPage
            },
            sound: {
                title: "Sound",
                body: soundPage
            },
            power: {
                title: Battery.available ? "Battery" : "Power mode",
                body: powerPage
            }
        })

    property bool pointerPin: false

    function openPage(key: string, keyed: bool): void {
        if (!root.pinned)
            root.pointerPin = !keyed;
        root.pinned = true;
        root.page = key;
        if (keyed)
            chain.start();
    }

    function back(keyed: bool): void {
        root.page = "";
        if (keyed)
            chain.start();
    }

    function hide(): void {
        root.pinned = false;
    }

    onShownPageChanged: {
        pageWheel.stop();
        pageView.contentY = 0;
    }

    Follow {
        id: paging

        target: root.page !== "" ? 1 : 0
        speed: Appearance.animation.resizeSpeed
        epsilon: 0.002
        onValueChanged: if (paging.value === 0 && root.page === "")
            root.shownPage = ""
    }

    onActiveChanged: if (!root.active)
        root.page = ""

    readonly property bool active: root.pinned || root.shownOff || linger.running || rail.pressed || root.dwelt && (root.held || grace.running)

    readonly property bool held: rail.containsMouse || rail.pressed || cardZone.containsMouse

    property bool dwelt: false

    onHeldChanged: {
        if (!root.held) {
            grace.restart();
            return;
        }
        grace.stop();
        if (reveal.value > 0.5)
            root.dwelt = true;
    }

    readonly property Item maskItem: root.pinned ? catcher : cardZone

    readonly property Item grabItem: rail.enabled ? rail : null

    property bool pinned: false

    onPinnedChanged: {
        if (root.pinned) {
            keys.forceActiveFocus();
            if (!root.pointerPin)
                chain.start();
            root.pointerPin = false;
        } else {
            chain.reset();
            root.page = "";
        }
    }

    Item {
        id: keys
    }

    FocusChain {
        id: chain

        scope: root.page !== "" ? pageColumn : main
        area: cardZone
        holder: keys
        scroller: root.page !== "" ? pageWheel : null
    }

    Keys.onPressed: event => {
        if (!root.pinned)
            return;
        if (event.key === Qt.Key_Escape && root.page !== "") {
            root.back(true);
            event.accepted = true;
        } else if (root.page === "" && event.key === Qt.Key_M && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            Audio.toggleMute();
            event.accepted = true;
        } else if (chain.handle(event)) {
            event.accepted = true;
        }
    }

    readonly property var blobs: [
        {
            x: root.width - root.panelWidth + (root.panelWidth + Appearance.sizes.melt) * (1 - reveal.value),
            y: root.panelY,
            w: root.panelWidth,
            h: root.panelHeight,
            radius: Appearance.rounding.large,
            smooth: Math.min(Appearance.sizes.melt, Math.min(root.panelWidth, root.panelHeight) / 2)
        }
    ]

    function nudge(wheel: var): void {
        const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
        const natural = wheel.inverted || (touchpad ? Compositor.naturalScrollTouchpad : Compositor.naturalScrollMouse);
        const notches = wheel.angleDelta.y / 120 * (natural ? -1 : 1);
        Audio.setVolume(Audio.volume + notches * root.step);
    }

    Follow {
        id: reveal

        speed: Appearance.animation.revealSpeed
        target: root.active ? 1 : 0
        epsilon: 0.005
    }

    LevelCover {
        active: reveal.value > 0.2
        kinds: ["volume", "brightness"].filter(kind => root.places[kind])
    }

    Timer {
        id: dwell

        interval: Appearance.animation.dwell
        running: rail.containsMouse && !root.dwelt
        onTriggered: root.dwelt = true
    }

    Timer {
        id: grace

        interval: Appearance.animation.grace
        onTriggered: root.dwelt = false
    }

    Timer {
        id: linger

        interval: Math.max(1, Config.values.screen.linger)
    }

    function stayFor(level: string): void {
        if (!root.hushed && Config.values.screen.linger > 0 && root.places[level])
            linger.restart();
    }

    Connections {
        target: Audio

        function onVolumeChanged(): void {
            root.stayFor("volume");
        }
    }

    Connections {
        target: Display

        function onLevelChanged(): void {
            root.stayFor("brightness");
        }

        function onKelvinChanged(): void {
            root.stayFor("nightlight");
        }
    }

    MouseArea {
        id: catcher

        Accessible.ignored: true

        anchors.fill: parent
        enabled: root.pinned
        visible: root.pinned

        onClicked: mouse => {
            if (!cardZone.contains(catcher.mapToItem(cardZone, mouse.x, mouse.y)))
                root.pinned = false;
        }
    }

    MouseArea {
        id: cardZone

        Accessible.role: Accessible.Pane
        Accessible.name: "Quick controls"

        anchors.right: parent.right
        y: root.panelY
        width: Math.max(root.border, root.panelWidth - (root.panelWidth + Appearance.sizes.melt) * (1 - reveal.value))
        height: root.panelHeight

        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        enabled: reveal.value > 0.01 && !root.shownOff

        onWheel: wheel => {
            if (root.page === "")
                root.nudge(wheel);
        }

        Item {
            id: stage

            x: Appearance.padding.large
            y: Appearance.padding.large
            width: root.contentWidth
            height: root.contentHeight
            clip: paging.value > 0 && paging.value < 1
            opacity: reveal.value

            Item {
                id: main

                x: -paging.value * Appearance.padding.huge * 2
                width: root.contentWidth
                implicitHeight: root.sections.total
                opacity: (1 - paging.value) * (1 - paging.value)
                visible: paging.value < 0.999
                enabled: root.page === ""

                Item {
                    width: parent.width
                    y: root.sections.tiles

                    PlacedTile {
                        id: network

                        key: "network"
                        icon: !Network.available ? "lan" : Network.enabled ? "wifi" : "wifi_off"
                        label: Network.available ? "Wi-Fi" : "Ethernet"
                        detail: Switches.networkState(Network.available, Network.enabled, Network.activeName, Network.wiredConnected)
                        on: Network.available ? Network.enabled : Network.wiredConnected

                        onToggled: Network.available ? Network.setEnabled(!Network.enabled) : root.openPage("network", false)
                        onOpened: keyed => root.openPage("network", keyed)
                    }

                    PlacedTile {
                        id: bluetooth

                        key: "bluetooth"
                        icon: Bluetooth.enabled ? "bluetooth" : "bluetooth_disabled"
                        label: "Bluetooth"
                        detail: !Bluetooth.enabled ? "Off" : Bluetooth.anyConnected ? Bluetooth.connectedDevices[0].name || "Connected" : "On"
                        on: Bluetooth.enabled

                        onToggled: Bluetooth.setEnabled(!Bluetooth.enabled)
                        onOpened: keyed => root.openPage("bluetooth", keyed)
                    }

                    PlacedTile {
                        id: sound

                        key: "sound"
                        icon: Audio.icon(Audio.volume, Audio.muted)
                        label: "Sound"
                        detail: Audio.muted ? "Muted" : Audio.deviceLabel(Audio.sink)
                        on: !Audio.muted

                        onToggled: Audio.toggleMute()
                        onOpened: keyed => root.openPage("sound", keyed)
                    }

                    PlacedTile {
                        id: power

                        key: "power"
                        icon: PowerProfile.icon(PowerProfile.profile)
                        label: Battery.available ? "Battery" : "Power mode"
                        detail: Switches.powerDetail(PowerProfile.available ? PowerProfile.label(PowerProfile.profile) : "", Battery.available, Battery.percentage)
                        on: Switches.powerRaised(PowerProfile.profile)

                        onToggled: PowerProfile.available ? PowerProfile.set(Switches.nextProfile(PowerProfile.choices, PowerProfile.profile)) : root.openPage("power", false)
                        onOpened: keyed => root.openPage("power", keyed)
                    }
                }

                Item {
                    width: parent.width
                    y: root.sections.switches

                    PlacedToggle {
                        id: quiet

                        key: "quiet"
                        icon: Notifications.quiet ? "do_not_disturb_on" : "do_not_disturb_off"
                        label: "Do not disturb"
                        on: Notifications.quiet

                        onToggled: Notifications.setQuiet(!Notifications.quiet, "")
                    }

                    PlacedToggle {
                        id: awake

                        key: "awake"
                        icon: "coffee"
                        label: "Keep awake"
                        on: Idle.awake

                        onToggled: Idle.awake = !Idle.awake
                    }

                    PlacedToggle {
                        id: microphone

                        key: "microphone"
                        icon: Audio.sourceMuted ? "mic_off" : "mic"
                        label: "Microphone"
                        on: !Audio.sourceMuted

                        onToggled: Audio.toggleSourceMute()
                    }

                    PlacedToggle {
                        id: dark

                        key: "dark"
                        icon: Appearance.light ? "light_mode" : "dark_mode"
                        label: "Dark mode"
                        on: !Appearance.light

                        onToggled: DarkMode.choose(Appearance.light ? "dark" : "light")
                    }

                    PlacedToggle {
                        id: record

                        key: "record"
                        Accessible.name: "Record"
                        Accessible.description: ScreenRecorder.recording ? ScreenRecorder.clock : ""

                        icon: ScreenRecorder.recording ? "stop_circle" : "screen_record"
                        label: ScreenRecorder.recording ? ScreenRecorder.clock : "Record"
                        on: ScreenRecorder.busy

                        onToggled: {
                            if (ScreenRecorder.recording) {
                                ScreenRecorder.stop();
                                return;
                            }
                            if (ScreenRecorder.busy)
                                return;
                            const screen = QsWindow.window?.screen?.name ?? "";
                            root.pinned = false;
                            ScreenRecorder.start("screen", false, screen, "");
                        }
                    }

                    PlacedToggle {
                        id: vpn

                        key: "vpn"
                        Accessible.name: "VPN"
                        Accessible.description: Tunnels.anyOn ? Tunnels.activeName : ""

                        icon: "vpn_lock"
                        label: Tunnels.anyOn && Tunnels.activeName ? Tunnels.activeName : "VPN"
                        measured: "VPN"
                        on: Tunnels.anyOn

                        onToggled: Tunnels.setFirst(!Tunnels.anyOn)
                    }
                }

                Item {
                    width: parent.width
                    y: root.sections.levels

                    PlacedLevel {
                        id: volume

                        key: "volume"
                        Accessible.name: "Volume"
                        Accessible.description: Audio.muted ? `${reading}, muted` : ""
                        icon: Audio.icon(Audio.volume, Audio.muted)
                        value: Audio.volume
                        from: 0
                        to: Audio.maxVolume
                        warnAbove: 1
                        step: root.step
                        dimmed: Audio.muted
                        reading: `${Math.round(Audio.volume * 100)}%`

                        onMoved: value => Audio.setVolume(value)
                    }

                    PlacedLevel {
                        key: "brightness"
                        Accessible.name: "Brightness"
                        icon: "brightness_6"
                        value: Display.levelKnown ? Display.level : 0
                        from: Display.floor
                        to: 1
                        dimmed: !Display.levelKnown
                        reading: Display.levelKnown ? `${Math.round(Display.level * 100)}%` : "..."

                        onMoved: value => Display.setLevel(value)
                    }

                    PlacedLevel {
                        key: "nightlight"
                        Accessible.name: "Night light"
                        icon: "nightlight"
                        value: Display.kelvin > 0 ? Display.kelvin : Display.lastWarm
                        from: Display.warmest
                        to: Display.neutral
                        step: (Display.neutral - Display.warmest) / 20
                        dimmed: !Display.warm
                        toggles: true
                        reading: Display.kelvin > 0 ? `${Display.kelvin}K` : "Off"

                        onMoved: value => Display.setWarmth(Math.round(value))
                        onToggled: Display.toggleWarm()
                    }
                }
            }

            Column {
                id: pageColumn

                x: (1 - paging.value) * Appearance.padding.huge * 2
                width: root.contentWidth
                spacing: root.sectionGap
                opacity: paging.value * paging.value
                visible: root.shownPage !== ""
                enabled: root.page !== ""

                Item {
                    id: header

                    width: parent.width
                    height: Appearance.sizes.rowHeight

                    Item {
                        id: backButton

                        Accessible.role: Accessible.Button
                        Accessible.name: "Back"
                        Accessible.onPressAction: if (backButton.enabled)
                            root.back(false)

                        readonly property bool keyable: true

                        function press(): void {
                            root.back(true);
                        }

                        width: parent.height
                        height: parent.height
                        scale: backPress.value

                        Follow {
                            id: backPress

                            target: backPointer.pressed ? Appearance.press.plate : 1
                            speed: Appearance.animation.revealSpeed
                            epsilon: Appearance.animation.fadeEpsilon
                            startsAtTarget: true
                        }

                        SquircleRect {
                            anchors.fill: parent
                            pill: "object"
                            color: backPointer.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                            rim: 1
                        }

                        FocusMark {
                            shown: backButton.activeFocus
                            pill: "object"
                        }

                        Icon {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: -Appearance.padding.hair
                            name: "chevron_left"
                            color: Appearance.colour.text
                        }

                        MouseArea {
                            id: backPointer

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: root.back(false)
                        }
                    }

                    StyledText {
                        anchors.left: backButton.right
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.pages[root.shownPage]?.title ?? ""
                        color: Appearance.colour.text
                        font.pixelSize: Appearance.font.size.large
                        elide: Text.ElideRight
                    }
                }

                Flickable {
                    id: pageView

                    width: parent.width
                    height: Math.max(0, root.pageHeight - header.height - root.sectionGap)
                    contentWidth: width
                    contentHeight: pageBody.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: pageView.contentHeight > pageView.height

                    WheelStep {
                        id: pageWheel

                        flick: pageView
                    }

                    Loader {
                        id: pageBody

                        width: pageView.width
                        active: root.shownPage !== ""
                        sourceComponent: root.pages[root.shownPage]?.body ?? null

                        onLoaded: {
                            pageBody.item.width = Qt.binding(() => pageBody.width);
                            if (pageBody.item.showing !== undefined)
                                pageBody.item.showing = Qt.binding(() => root.page !== "" && root.active);
                        }
                    }
                }
            }
        }
    }

    component PlacedTile: QuickTile {
        property string key: ""
        readonly property var place: root.places[key] ?? null

        x: place?.x ?? 0
        y: place?.y ?? 0
        width: place?.width ?? implicitWidth
        visible: !!place
    }

    component PlacedToggle: QuickToggle {
        property string key: ""
        readonly property var place: root.places[key] ?? null

        x: place?.x ?? 0
        y: place?.y ?? 0
        width: place?.width ?? implicitWidth
        visible: !!place
        plated: visible && x === 0 && width === root.contentWidth
    }

    component PlacedLevel: LevelBar {
        property string key: ""
        readonly property var place: root.places[key] ?? null

        x: place?.x ?? 0
        y: place?.y ?? 0
        width: place?.width ?? root.contentWidth
        visible: !!place
    }

    Component {
        id: networkPage

        NetworkMenu {}
    }

    Component {
        id: bluetoothPage

        BluetoothMenu {}
    }

    Component {
        id: soundPage

        SoundMenu {}
    }

    Component {
        id: powerPage

        BatteryMenu {}
    }

    MouseArea {
        id: rail

        Accessible.ignored: true

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.grab
        height: parent.height * Config.values.screen.grabFraction
        enabled: !root.edgeless && !root.shownOff && Config.values.quick.edge

        property real fromY: 0
        property real fromVolume: 0

        hoverEnabled: true

        acceptedButtons: Qt.LeftButton

        onPressed: mouse => {
            rail.fromY = mouse.y;
            rail.fromVolume = Audio.volume;
        }

        onPositionChanged: mouse => {
            if (rail.pressed)
                Audio.setVolume(rail.fromVolume + (rail.fromY - mouse.y) * root.perPixel);
        }

        onWheel: wheel => root.nudge(wheel)
    }

    readonly property real perPixel: Audio.maxVolume / Math.max(1, rail.height)
}
