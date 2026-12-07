pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.components
import qs.services
import "arc-geometry.js" as Geo

Item {
    id: root

    required property real border

    property bool engaged: true

    signal pageWanted(string key)

    readonly property real unit: Appearance.sizes.rowHeight / 42
    readonly property real ring: Math.round(176 * root.unit)
    readonly property real hole: Math.round(root.ring * 0.42)
    readonly property real gap: Math.max(3, Math.round(4 * root.unit))
    readonly property real corner: Math.round(14 * root.unit)
    readonly property real push: Math.round(8 * root.unit)
    readonly property real bandWidth: Math.round(30 * root.unit)
    readonly property real growth: Math.round(6 * root.unit)
    readonly property real bandInner: root.ring + Math.round(14 * root.unit)
    readonly property real reach: root.bandInner + root.bandWidth + root.growth
    readonly property real deadZone: Math.max(root.hole / 2, 32 * root.unit)
    readonly property real engageAt: root.ring + Math.round(6 * root.unit)
    readonly property real lockTravel: 14 * root.unit
    readonly property real pillHeight: Math.round(36 * root.unit)
    readonly property real pillGap: Math.round(16 * root.unit)
    readonly property real margin: Math.round(12 * root.unit)
    readonly property real pad: Appearance.padding.large * 2
    readonly property int holdDelay: 500
    readonly property int holdQuiet: 120

    readonly property real grab: Config.values.control.touchEdges ? Math.max(root.border, Appearance.sizes.minTarget) : root.border
    readonly property real step: Config.values.volume.step

    readonly property bool hasNetwork: Network.available || Network.wiredAvailable

    readonly property var items: [root.hasNetwork ? {
            key: "network",
            icon: !Network.available ? "lan" : Network.enabled ? "wifi" : "wifi_off",
            label: Network.available ? "Wi-Fi" : "Ethernet",
            detail: Network.available && Network.enabled && Network.activeName ? Network.activeName : Network.wiredConnected ? "Ethernet" : Network.available && !Network.enabled ? "Off" : "Not connected",
            on: Network.available ? Network.enabled : Network.wiredConnected,
            page: "network",
            pageTitle: "Network"
        } : null, Bluetooth.available ? {
            key: "bluetooth",
            icon: Bluetooth.enabled ? "bluetooth" : "bluetooth_disabled",
            label: "Bluetooth",
            detail: !Bluetooth.enabled ? "Off" : Bluetooth.anyConnected ? Bluetooth.connectedDevices[0].name || "Connected" : "On",
            on: Bluetooth.enabled,
            page: "bluetooth",
            pageTitle: "Bluetooth"
        } : null, {
            key: "quiet",
            icon: Notifications.quiet ? "do_not_disturb_on" : "do_not_disturb_off",
            label: "Do not disturb",
            detail: Notifications.quiet ? "On" : "Off",
            on: Notifications.quiet,
            page: "",
            pageTitle: ""
        }, Audio.source ? {
            key: "microphone",
            icon: Audio.sourceMuted ? "mic_off" : "mic",
            label: "Microphone",
            detail: Audio.sourceMuted ? "Muted" : "On",
            on: !Audio.sourceMuted,
            page: "sound",
            pageTitle: "Sound"
        } : null, {
            key: "dark",
            icon: Appearance.light ? "light_mode" : "dark_mode",
            label: "Dark mode",
            detail: Appearance.light ? "Off" : "On",
            on: !Appearance.light,
            page: "",
            pageTitle: ""
        }, {
            key: "awake",
            icon: "coffee",
            label: "Keep awake",
            detail: Idle.awake ? "On" : "Off",
            on: Idle.awake,
            page: "",
            pageTitle: ""
        }, ScreenRecorder.enabled && ScreenRecorder.ready ? {
            key: "record",
            icon: ScreenRecorder.recording ? "stop_circle" : "screen_record",
            label: ScreenRecorder.recording ? ScreenRecorder.clock : "Record",
            detail: ScreenRecorder.recording ? "Recording" : "",
            on: ScreenRecorder.busy,
            page: "",
            pageTitle: ""
        } : null, Tunnels.list.length > 0 ? {
            key: "vpn",
            icon: "vpn_lock",
            label: "VPN",
            detail: Tunnels.anyOn ? Tunnels.activeName || "On" : "Off",
            on: Tunnels.anyOn,
            page: "network",
            pageTitle: "Network"
        } : null].filter(item => item !== null)

    readonly property real warmthLevel: Display.kelvin > 0 ? Geo.fromLevel(Display.kelvin, Display.neutral, Display.warmest) : 0

    readonly property var levels: [Display.brightnessReady ? {
            key: "brightness",
            icon: "brightness_6",
            label: "Brightness",
            value: Display.levelKnown ? Geo.fromLevel(Display.level, Display.floor, 1) : 0,
            reading: Display.levelKnown ? `${Math.round(Display.level * 100)}%` : "",
            step: 1 / 20
        } : null, {
            key: "warmth",
            icon: "nightlight",
            label: "Warmth",
            value: root.warmthLevel,
            reading: Display.kelvin > 0 ? `${Display.kelvin}K` : "Off",
            step: 1 / 20
        }, Audio.sink ? {
            key: "volume",
            icon: Audio.icon(Audio.volume, Audio.muted),
            label: "Volume",
            value: Geo.fromLevel(Audio.volume, 0, Audio.maxVolume),
            reading: Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`,
            step: root.step / Math.max(0.01, Audio.maxVolume)
        } : null].filter(level => level !== null)

    function setLevel(key: string, value: real): void {
        const v = Math.max(0, Math.min(1, value));
        if (key === "brightness")
            Display.setLevel(Geo.toLevel(v, Display.floor, 1));
        else if (key === "volume")
            Audio.setVolume(Geo.toLevel(v, 0, Audio.maxVolume));
        else if (key === "warmth")
            Display.setWarmth(v < 0.02 ? 0 : Math.round(Geo.toLevel(v, Display.neutral, Display.warmest)));
    }

    function run(key: string): void {
        if (key === "network") {
            if (Network.available)
                Network.setEnabled(!Network.enabled);
            else
                root.pageWanted("network");
        } else if (key === "bluetooth") {
            Bluetooth.setEnabled(!Bluetooth.enabled);
        } else if (key === "quiet") {
            Notifications.setQuiet(!Notifications.quiet, "");
        } else if (key === "microphone") {
            Audio.toggleSourceMute();
        } else if (key === "dark") {
            DarkMode.choose(Appearance.light ? "dark" : "light");
        } else if (key === "awake") {
            Idle.awake = !Idle.awake;
        } else if (key === "vpn") {
            Tunnels.setFirst(!Tunnels.anyOn);
        } else if (key === "record") {
            if (ScreenRecorder.recording) {
                ScreenRecorder.stop();
            } else if (!ScreenRecorder.busy) {
                const screen = root.QsWindow.window?.screen?.name ?? "";
                root.hide();
                ScreenRecorder.start("screen", false, screen, "");
            }
        }
    }

    property bool open: false
    property real originY: root.height / 2
    property int hover: -1
    property int band: -1
    property bool locked: false
    property real lockPhi: 0
    property bool pressing: false
    property bool wandered: false
    property string gesture: ""
    property int pressedSlice: -1
    property double holdAt: 0
    property real holdProgress: 0
    readonly property bool armed: root.holdProgress >= 1
    property var weights: []
    property var pushes: []
    property var growths: []

    readonly property bool active: root.open || bloom.value > 0.001

    readonly property Item maskItem: stage
    readonly property Item grabItem: rail

    readonly property real fullSpan: Geo.radians(Geo.spanFor(root.items.length, false))
    readonly property real span: root.fullSpan * (0.55 + 0.45 * Math.max(0, bloom.value))
    readonly property real spread: 0.6 + 0.4 * bloom.value

    readonly property var slices: Geo.layout(root.weights.length === root.items.length ? root.weights : root.items.map(() => 1), root.span)
    readonly property var bandArcs: Geo.bands(root.levels.length, root.span, root.gap, root.bandInner + root.bandWidth / 2)

    readonly property real centreX: stage.width
    readonly property real centreY: root.reach + root.pad

    readonly property var wedges: root.slices.map((slice, i) => {
        const out = root.pushes[i] ?? 0;
        const dir = Geo.along(slice.mid, -1);
        return {
            cx: root.centreX + dir.x * out,
            cy: root.centreY + dir.y * out,
            from: slice.from,
            to: slice.to,
            mid: slice.mid,
            inner: root.hole * root.spread,
            outer: root.ring * root.spread,
            corner: root.corner * (1 + 0.6 * out / Math.max(1, root.push))
        };
    })

    readonly property var tracks: root.bandArcs.map((arc, i) => ({
                from: arc.top,
                to: arc.bottom,
                arc: arc,
                inner: root.bandInner * root.spread,
                outer: (root.bandInner + root.bandWidth + (root.growths[i] ?? 0)) * root.spread
            }))

    readonly property string outline: root.wedges.map(w => Geo.wedgePath(w.cx, w.cy, -1, w.inner, w.outer, w.from, w.to, root.gap, w.corner)).concat(root.tracks.map(t => Geo.capsulePath(root.centreX, root.centreY, -1, t.inner, t.outer, t.from, t.to))).join(" ")

    onItemsChanged: if (root.weights.length !== root.items.length) {
        root.weights = root.items.map(() => 1);
        root.pushes = root.items.map(() => 0);
        root.hover = -1;
    }
    onLevelsChanged: if (root.growths.length !== root.levels.length)
        root.growths = root.levels.map(() => 0)

    function setAt(list: string, index: int, value: real, size: int, rest: real): void {
        const next = root[list].length === size ? root[list].slice() : Array.from({
            length: size
        }, () => rest);
        next[index] = value;
        root[list] = next;
    }

    function openAt(y: real): void {
        if (!root.engaged)
            return;
        if (!root.open)
            root.originY = Geo.originY(y, 0, root.height, root.reach, root.fullSpan, root.pillHeight + root.pillGap, root.margin);
        root.open = true;
        grace.stop();
    }

    function hide(): void {
        root.open = false;
        root.pressing = false;
        root.locked = false;
        root.gesture = "";
        root.hover = -1;
        root.band = -1;
        root.holdProgress = 0;
    }

    function polarOf(x: real, y: real): var {
        return Geo.polar(x - root.width, y - root.originY, -1);
    }

    function levelValue(index: int, phi: real): void {
        const level = root.levels[index];
        if (level)
            root.setLevel(level.key, Geo.bandValue(phi, root.bandArcs[index]));
    }

    function setHover(index: int): void {
        if (root.hover === index)
            return;
        root.hover = index;
        root.holdAt = Date.now();
        root.holdProgress = 0;
    }

    function track(x: real, y: real): void {
        if (!root.open)
            return;
        const p = root.polarOf(x, y);
        if (root.locked) {
            if (p.r < root.ring * 0.96 && root.gesture === "drag") {
                root.locked = false;
                root.band = -1;
            } else {
                root.levelValue(root.band, p.phi);
                return;
            }
        }
        if (p.r >= root.deadZone && root.pressing)
            root.wandered = true;
        if (p.r < root.deadZone) {
            root.setHover(-1);
            root.band = -1;
            return;
        }
        if (p.r >= root.engageAt && root.levels.length > 0) {
            const b = Geo.bandAt(p.phi, root.bandArcs);
            if (root.band !== b) {
                root.band = b;
                root.lockPhi = p.phi;
            }
            if (root.gesture === "drag" && root.pressing && Math.abs(p.phi - root.lockPhi) * p.r >= root.lockTravel) {
                root.locked = true;
                root.setHover(-1);
                root.levelValue(b, p.phi);
                return;
            }
            if (root.gesture !== "drag")
                root.setHover(-1);
            else
                root.setHover(Geo.sliceAt(p.phi, root.slices));
            return;
        }
        root.band = -1;
        root.setHover(Geo.sliceAt(p.phi, root.slices));
    }

    function press(x: real, y: real, fromEdge: bool): void {
        if (!root.open)
            root.openAt(y);
        const p = root.polarOf(x, y);
        root.pressing = true;
        root.wandered = false;
        root.track(x, y);
        if (fromEdge || p.r < root.deadZone) {
            root.gesture = "drag";
        } else if (root.band >= 0 && p.r >= root.engageAt) {
            root.gesture = "band";
            root.locked = true;
            root.setHover(-1);
            root.levelValue(root.band, p.phi);
        } else {
            root.gesture = "slice";
            root.pressedSlice = root.hover;
            root.holdAt = Date.now();
            root.holdProgress = 0;
        }
    }

    function release(x: real, y: real): void {
        root.track(x, y);
        const gesture = root.gesture;
        const picked = root.items[root.hover];
        const armed = root.armed;
        root.pressing = false;
        root.locked = false;
        root.gesture = "";
        root.holdProgress = 0;
        if (gesture === "drag" && !root.wandered) {
            root.setHover(-1);
        } else if (gesture === "drag") {
            if (picked && armed && picked.page)
                root.pageWanted(picked.page);
            else if (picked)
                root.run(picked.key);
            root.hide();
        } else if (gesture === "slice" && picked && root.hover === root.pressedSlice) {
            if (armed && picked.page) {
                root.pageWanted(picked.page);
                root.hide();
            } else {
                root.run(picked.key);
            }
        }
        root.pressedSlice = -1;
    }

    function nudge(wheel: var): void {
        const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
        const natural = wheel.inverted || (touchpad ? Compositor.naturalScrollTouchpad : Compositor.naturalScrollMouse);
        const notches = wheel.angleDelta.y / 120 * (natural ? -1 : 1);
        const level = root.open && root.band >= 0 ? root.levels[root.band] : null;
        if (level)
            root.setLevel(level.key, level.value + notches * level.step);
        else
            Audio.setVolume(Audio.volume + notches * root.step);
    }

    Spring {
        id: bloom

        target: root.open ? 1 : 0
        stiffness: root.open ? 700 : 1400
        damping: Geo.dampingFor(bloom.stiffness, root.open ? 0.72 : 1)
        epsilon: 0.001
    }

    FrameAnimation {
        running: root.pressing && root.gesture !== "band" && root.hover >= 0 && !!root.items[root.hover]?.page && !root.armed
        onTriggered: root.holdProgress = Geo.holdProgress(Date.now() - root.holdAt, root.holdDelay, root.holdQuiet)
    }

    Timer {
        id: dwell

        interval: Appearance.animation.dwell
        running: rail.containsMouse && !root.open && !rail.pressed
        onTriggered: root.openAt(rail.mapToItem(root, rail.mouseX, rail.mouseY).y)
    }

    Timer {
        id: grace

        interval: Appearance.animation.grace
        onTriggered: if (!zone.containsMouse && !root.pressing && !rail.containsMouse)
            root.hide()
    }

    LevelCover {
        active: root.open
        kinds: ["volume", "brightness"]
    }

    MouseArea {
        id: rail

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.grab
        height: parent.height * Config.values.screen.grabFraction
        enabled: root.engaged && (!root.open || rail.pressed)
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        onPressed: mouse => {
            const at = rail.mapToItem(root, mouse.x, mouse.y);
            root.press(at.x, at.y, true);
        }
        onPositionChanged: mouse => {
            if (!rail.pressed)
                return;
            const at = rail.mapToItem(root, mouse.x, mouse.y);
            root.track(at.x, at.y);
        }
        onReleased: mouse => {
            const at = rail.mapToItem(root, mouse.x, mouse.y);
            root.release(at.x, at.y);
        }
        onCanceled: root.hide()
        onWheel: wheel => root.nudge(wheel)
    }

    Item {
        id: stage

        x: root.width - stage.width
        y: root.originY - root.centreY
        width: root.reach + root.pad
        height: (root.reach + root.pad) * 2
        visible: root.active
        opacity: Math.min(1, Math.max(0, bloom.value) * 1.6)

        Shape {
            id: mask

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: true
            visible: false

            ShapePath {
                fillColor: "white"
                strokeWidth: 0
                strokeColor: "transparent"
                fillRule: ShapePath.WindingFill

                PathSvg {
                    path: root.outline
                }
            }
        }

        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 0
            }

            GlassPanel {
                anchors.fill: parent
                radius: 0
                raise: 1
            }
        }

        Repeater {
            model: root.items.length

            delegate: Item {
                id: slice

                required property int index

                readonly property var item: root.items[slice.index] ?? null
                readonly property var wedge: root.wedges[slice.index] ?? null
                readonly property bool hovered: root.hover === slice.index && !root.locked
                readonly property bool on: slice.item?.on ?? false
                readonly property real middle: slice.wedge ? (slice.wedge.inner + slice.wedge.outer) / 2 : 0
                readonly property var spot: slice.wedge ? Geo.along(slice.wedge.mid, -1) : ({
                        x: 0,
                        y: 0
                    })

                anchors.fill: parent
                opacity: root.locked ? 0.38 : 1
                scale: root.locked ? 0.94 : 1
                transformOrigin: Item.Right

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.still ? 0 : 100
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.still ? 0 : 100
                    }
                }

                Spring {
                    id: weight

                    target: slice.hovered ? 1.32 : 1
                    stiffness: 1400
                    damping: Geo.dampingFor(1400, 0.9)
                    epsilon: 0.001
                    onValueChanged: root.setAt("weights", slice.index, weight.value, root.items.length, 1)
                }

                Spring {
                    id: out

                    target: slice.hovered ? root.push + (root.armed ? 4 * root.unit : 0) : 0
                    stiffness: 800
                    damping: Geo.dampingFor(800, 0.6)
                    epsilon: 0.05
                    onValueChanged: root.setAt("pushes", slice.index, out.value, root.items.length, 0)
                }

                FollowColour {
                    id: tone

                    target: slice.on ? (slice.hovered ? Appearance.blend(Appearance.colour.chosen, Appearance.colour.onChosen, 0.12) : Appearance.colour.chosen) : slice.hovered ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                    speed: Appearance.animation.revealSpeed
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: !!slice.wedge

                    ShapePath {
                        fillColor: tone.value
                        strokeColor: slice.on ? "transparent" : Appearance.colour.rim
                        strokeWidth: 1

                        PathSvg {
                            path: slice.wedge ? Geo.wedgePath(slice.wedge.cx, slice.wedge.cy, -1, slice.wedge.inner, slice.wedge.outer, slice.wedge.from, slice.wedge.to, root.gap, slice.wedge.corner) : ""
                        }
                    }

                    ShapePath {
                        fillColor: Appearance.withAlpha(slice.on ? Appearance.colour.onChosen : Appearance.colour.accent, 0.35)
                        strokeWidth: 0
                        strokeColor: "transparent"

                        PathSvg {
                            path: slice.hovered && root.holdProgress > 0 && slice.wedge ? Geo.wedgePath(slice.wedge.cx, slice.wedge.cy, -1, slice.wedge.inner, slice.wedge.inner + (slice.wedge.outer - slice.wedge.inner) * root.holdProgress, slice.wedge.from, slice.wedge.to, root.gap, slice.wedge.corner) : ""
                        }
                    }
                }

                Icon {
                    x: (slice.wedge?.cx ?? 0) + slice.spot.x * slice.middle - width / 2
                    y: (slice.wedge?.cy ?? 0) + slice.spot.y * slice.middle - height / 2
                    name: root.armed && slice.hovered ? "open_in_new" : slice.item?.icon ?? ""
                    fill: slice.on ? 1 : 0
                    color: slice.on ? Appearance.colour.onChosen : Appearance.colour.text
                    scale: slice.hovered ? 1.12 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: Appearance.still ? 0 : 160
                            easing.type: Easing.OutBack
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.levels.length

            delegate: Item {
                id: band

                required property int index

                readonly property var level: root.levels[band.index] ?? null
                readonly property var arc: root.tracks[band.index] ?? null
                readonly property bool lit: root.band === band.index && (root.locked || root.gesture !== "drag")
                readonly property real middle: band.arc ? (band.arc.inner + band.arc.outer) / 2 : 0
                readonly property real thumb: band.arc ? Geo.valueAngle(shown.value, band.arc.arc) : 0
                readonly property var thumbDir: Geo.along(band.thumb, -1)
                readonly property var iconDir: band.arc ? Geo.along(band.arc.to - (band.arc.outer - band.arc.inner) / 2 / Math.max(1, band.middle), -1) : ({
                        x: 0,
                        y: 0
                    })

                anchors.fill: parent

                Spring {
                    id: shown

                    target: band.level?.value ?? 0
                    stiffness: 2400
                    damping: Geo.dampingFor(2400, 1)
                    epsilon: 0.001
                }

                Spring {
                    id: swell

                    target: root.locked && root.band === band.index ? root.growth : 0
                    stiffness: 800
                    damping: Geo.dampingFor(800, 0.8)
                    epsilon: 0.05
                    onValueChanged: root.setAt("growths", band.index, swell.value, root.levels.length, 0)
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: !!band.arc

                    ShapePath {
                        fillColor: band.lit ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                        strokeColor: Appearance.colour.rim
                        strokeWidth: 1

                        PathSvg {
                            path: band.arc ? Geo.capsulePath(root.centreX, root.centreY, -1, band.arc.inner, band.arc.outer, band.arc.from, band.arc.to) : ""
                        }
                    }

                    ShapePath {
                        fillColor: Appearance.colour.chosen
                        strokeWidth: 0
                        strokeColor: "transparent"

                        PathSvg {
                            path: band.arc && shown.value > 0.001 ? Geo.capsulePath(root.centreX, root.centreY, -1, band.arc.inner, band.arc.outer, Math.min(band.thumb - (band.arc.outer - band.arc.inner) / 2 / Math.max(1, band.middle), band.arc.to - 0.001), band.arc.to) : ""
                        }
                    }
                }

                SquircleRect {
                    readonly property real length: band.arc ? band.arc.outer - band.arc.inner + 12 * root.unit : 0

                    x: root.centreX + band.thumbDir.x * band.middle - width / 2
                    y: root.centreY + band.thumbDir.y * band.middle - height / 2
                    width: length
                    height: band.lit ? 2 : 4
                    pill: "object"
                    color: Appearance.colour.text
                    rotation: Math.atan2(band.thumbDir.y, band.thumbDir.x) * 180 / Math.PI
                    visible: !!band.arc
                }

                Icon {
                    x: root.centreX + band.iconDir.x * band.middle - width / 2
                    y: root.centreY + band.iconDir.y * band.middle - height / 2
                    size: Math.round(Appearance.font.iconSize * 0.8)
                    name: band.level?.icon ?? ""
                    fill: 1
                    color: shown.value > 0.12 ? Appearance.colour.onChosen : Appearance.colour.text
                }
            }
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            enabled: root.open
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton

            onPressed: mouse => {
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                root.press(at.x, at.y, false);
            }
            onPositionChanged: mouse => {
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                root.track(at.x, at.y);
            }
            onReleased: mouse => {
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                root.release(at.x, at.y);
            }
            onContainsMouseChanged: {
                if (zone.containsMouse)
                    grace.stop();
                else if (!root.pressing)
                    grace.restart();
            }
            onExited: if (!root.pressing) {
                root.setHover(-1);
                root.band = -1;
            }
            onWheel: wheel => root.nudge(wheel)
        }
    }

    GlassPanel {
        id: pill

        readonly property var item: root.hover >= 0 ? root.items[root.hover] : null
        readonly property var level: root.band >= 0 && (root.locked || root.gesture !== "drag") ? root.levels[root.band] : null
        readonly property string title: pill.level ? pill.level.label : pill.item ? (root.armed && pill.item.page ? `Open ${pill.item.pageTitle}` : pill.item.label) : ""
        readonly property string note: pill.level ? pill.level.reading : pill.item && !root.armed ? pill.item.detail : ""

        pill: "object"
        width: words.implicitWidth + Appearance.padding.large * 2
        height: root.pillHeight
        x: Math.min(root.width - root.border - root.margin - pill.width, root.width - root.reach * 0.55 - pill.width / 2)
        y: root.originY - root.reach * Math.sin(Math.min(Math.PI / 2, root.fullSpan / 2)) - root.pillGap - pill.height
        visible: root.open && pill.title !== ""
        opacity: stage.opacity

        Row {
            id: words

            anchors.centerIn: parent
            spacing: Appearance.padding.normal

            StyledText {
                text: pill.title
                color: Appearance.colour.text
            }

            StyledText {
                visible: pill.note !== ""
                text: pill.note
                color: Appearance.colour.textDim
            }
        }
    }
}
