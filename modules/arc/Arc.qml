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

    Accessible.role: Accessible.Pane
    Accessible.name: "Arc"

    required property real border

    property bool engaged: true

    signal pageWanted(string key)
    signal flashed(string key)
    signal committed

    property bool held: false

    onEngagedChanged: if (!root.engaged)
        root.hide()
    onHeldChanged: root.hold()
    onHeightChanged: if (root.held)
        root.hold()

    function hold(): void {
        if (root.held && root.engaged) {
            root.originY = root.height / 2;
            root.open = true;
            grace.stop();
        } else if (root.open && !root.held && root.wasHeld) {
            root.hide();
        }
        root.wasHeld = root.held;
    }

    property bool wasHeld: false

    readonly property real size: Number.isFinite(Config.values.arc.size) ? Math.max(1, Config.values.arc.size) : 1.5
    readonly property real unit: Appearance.sizes.rowHeight / 42 * root.size
    readonly property real ring: Math.round(176 * root.unit)
    readonly property real hole: Math.round(root.ring * 0.42)
    readonly property real gap: Math.max(3, Math.round(4 * root.unit))
    readonly property real corner: Math.round(22 * root.unit)
    readonly property real push: Math.round(8 * root.unit)
    readonly property real ringGap: Math.round(6 * root.unit)
    readonly property real thick: Math.round(64 * root.unit)
    readonly property real slotLength: Math.round(72 * root.unit)
    readonly property real bandWidth: Math.round(30 * root.unit)
    readonly property real growth: Math.round(6 * root.unit)
    readonly property real bandInner: root.appsOpen ? root.boundsOf(root.path.length).inner : root.ring + Math.round(14 * root.unit)
    readonly property real bandReach: root.bandInner + root.bandWidth + root.growth
    readonly property real deadZone: Math.max(root.hole / 2, 32 * root.unit)
    readonly property real engageAt: root.bandInner - Math.round(8 * root.unit)
    readonly property real lockTravel: 14 * root.unit
    readonly property real reachOut: 8 * root.unit
    readonly property real pillHeight: Math.round(36 * root.unit)
    readonly property real pillGap: Math.round(16 * root.unit)
    readonly property real margin: Math.round(12 * root.unit)
    readonly property real pad: Appearance.padding.large * 2

    readonly property real grab: Config.values.control.touchEdges ? Math.max(root.border, Appearance.sizes.minTarget) : root.border
    readonly property real step: Config.values.volume.step

    readonly property bool hasNetwork: Network.available || Network.wiredAvailable
    readonly property bool hasPower: PowerProfile.available && PowerProfile.choices.length > 1

    readonly property var items: {
        const rest = root.childrenOf("more").length > 0;
        const list = QuickSet.arrange(root.everyItem).filter(item => rest || item.key !== "more");
        return list.length ? list : root.everyItem;
    }

    readonly property var everyItem: [root.hasNetwork ? {
            key: "network",
            icon: !Network.available ? "lan" : Network.enabled ? "wifi" : "wifi_off",
            label: Network.available ? "Wi-Fi" : "Ethernet",
            detail: Network.available && Network.enabled && Network.activeName ? Network.activeName : Network.wiredConnected ? "Ethernet" : Network.available && !Network.enabled ? "Off" : "Not connected",
            on: Network.available ? Network.enabled : Network.wiredConnected,
            ring: true,
            act: Network.available
        } : null, Bluetooth.available ? {
            key: "bluetooth",
            icon: Bluetooth.enabled ? "bluetooth" : "bluetooth_disabled",
            label: "Bluetooth",
            detail: !Bluetooth.enabled ? "Off" : Bluetooth.anyConnected ? Bluetooth.connectedDevices[0].name || "Connected" : "On",
            on: Bluetooth.enabled,
            ring: true,
            act: true
        } : null, Audio.sink ? {
            key: "sound",
            icon: Audio.icon(Audio.volume, Audio.muted),
            label: "Sound",
            detail: Audio.muted ? "Muted" : Audio.deviceLabel(Audio.sink),
            on: !Audio.muted,
            ring: true,
            act: true
        } : null, {
            key: "quiet",
            icon: Notifications.quiet ? "do_not_disturb_on" : "do_not_disturb_off",
            label: "Do not disturb",
            detail: Notifications.quiet ? "On" : "Off",
            on: Notifications.quiet,
            act: true
        }, {
            key: "more",
            icon: "more_horiz",
            label: "More",
            detail: "",
            on: false,
            ring: true,
            act: false
        }].filter(item => item !== null)

    readonly property var soundApps: root.open && Audio.sink ? Mixer.appsOf(Mixer.shownOf(Audio.playing), false).filter(app => app.name !== "banditshell") : []

    readonly property bool appsOpen: root.path.length > 0 && root.path[root.path.length - 1].key === "sound.apps"

    function appIcon(app: var): string {
        const art = Apps.iconSourceFor([app.binary, app.name, app.display]);
        return art ? `image:${art}` : Mixer.iconOf(app);
    }

    function percent(v: real, muted: bool): string {
        return muted ? "Muted" : `${Math.round(v * 100)}%`;
    }

    function signalIcon(strength: real): string {
        const s = strength || 0;
        return s > 0.75 ? "signal_wifi_4_bar" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }

    function childrenOf(key: string): var {
        if (key === "network") {
            const known = Network.available && Network.enabled ? Network.knownNetworks.slice().sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0)) : [];
            return known.map(n => ({
                        key: `wifi:${n.name}`,
                        icon: root.signalIcon(n.signalStrength),
                        label: n.name,
                        detail: n.connected ? "Connected" : "",
                        on: n.connected,
                        act: !n.connected,
                        ref: n
                    })).concat([
                {
                    key: "network.page",
                    icon: "open_in_new",
                    label: "All networks",
                    detail: "",
                    on: false,
                    page: "network"
                }
            ]);
        }
        if (key === "bluetooth") {
            const known = Bluetooth.enabled ? Bluetooth.known.slice().sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0)) : [];
            return known.map(d => ({
                        key: `bt:${d.address}`,
                        icon: Bluetooth.icon(d),
                        label: d.name || d.address,
                        detail: Bluetooth.stateLabel(d),
                        on: d.connected,
                        act: true,
                        ref: d
                    })).concat([
                {
                    key: "bluetooth.page",
                    icon: "open_in_new",
                    label: "All devices",
                    detail: "",
                    on: false,
                    page: "bluetooth"
                }
            ]);
        }
        if (key === "sound") {
            return [
                {
                    key: "sound.outputs",
                    icon: Audio.deviceIcon(Audio.sink),
                    label: "Outputs",
                    detail: Audio.deviceLabel(Audio.sink),
                    on: false,
                    ring: true
                },
                Audio.source ? {
                    key: "sound.inputs",
                    icon: "mic",
                    label: "Inputs",
                    detail: Audio.deviceLabel(Audio.source),
                    on: false,
                    ring: true
                } : null,
                Audio.source && !QuickSet.settings.hidden.includes("microphone") ? {
                    key: "microphone",
                    icon: Audio.sourceMuted ? "mic_off" : "mic",
                    label: "Microphone",
                    detail: Audio.sourceMuted ? "Muted" : "On",
                    on: !Audio.sourceMuted,
                    act: true
                } : null,
                {
                    key: "sound.apps",
                    icon: "apps",
                    label: "Apps",
                    detail: root.soundApps.length === 1 ? "1 app" : root.soundApps.length ? `${root.soundApps.length} apps` : "",
                    on: false,
                    ring: !!Audio.source || root.soundApps.length > 0,
                    page: "sound"
                }
            ].filter(item => item !== null);
        }
        if (key === "sound.outputs" || key === "sound.inputs") {
            const outputs = key === "sound.outputs";
            const current = outputs ? Audio.sink : Audio.source;
            return (outputs ? Audio.sinks : Audio.sources).map(node => ({
                        key: `${outputs ? "out" : "in"}:${node.id}`,
                        icon: Audio.deviceIcon(node),
                        label: Audio.deviceLabel(node),
                        detail: node === current ? "In use" : "",
                        on: node === current,
                        act: true,
                        ref: node
                    }));
        }
        if (key === "power") {
            return PowerProfile.choices.map(choice => ({
                        key: `profile:${choice}`,
                        icon: PowerProfile.icon(choice),
                        label: PowerProfile.label(choice),
                        detail: choice === PowerProfile.profile ? "In use" : "",
                        on: choice === PowerProfile.profile,
                        act: true,
                        ref: choice
                    }));
        }
        if (key === "more") {
            return QuickSet.arrange([
                root.hasPower ? {
                    key: "power",
                    icon: PowerProfile.icon(PowerProfile.profile),
                    label: "Power mode",
                    detail: PowerProfile.label(PowerProfile.profile),
                    on: !!PowerProfile.profile && PowerProfile.profile !== "balanced",
                    ring: true,
                    act: true
                } : null,
                {
                    key: "dark",
                    icon: Appearance.light ? "light_mode" : "dark_mode",
                    label: "Dark mode",
                    detail: Appearance.light ? "Off" : "On",
                    on: !Appearance.light,
                    act: true
                },
                {
                    key: "awake",
                    icon: "coffee",
                    label: "Keep awake",
                    detail: Idle.awake ? "On" : "Off",
                    on: Idle.awake,
                    act: true
                },
                ScreenRecorder.enabled && ScreenRecorder.ready ? {
                    key: "record",
                    icon: ScreenRecorder.recording ? "stop_circle" : "screen_record",
                    label: ScreenRecorder.recording ? ScreenRecorder.clock : "Record",
                    detail: ScreenRecorder.recording ? "Recording" : "",
                    on: ScreenRecorder.busy,
                    act: true
                } : null,
                Tunnels.list.length > 0 ? {
                    key: "vpn",
                    icon: "vpn_lock",
                    label: "VPN",
                    detail: Tunnels.anyOn ? Tunnels.activeName || "On" : "Off",
                    on: Tunnels.anyOn,
                    act: true
                } : null
            ].filter(item => item !== null));
        }
        return [];
    }

    function fit(list: var, capacity: int): var {
        if (list.length <= capacity)
            return list;
        const tail = list[list.length - 1];
        return tail.page ? list.slice(0, capacity - 1).concat([tail]) : list.slice(0, capacity);
    }

    function tap(item: var): void {
        if (!item)
            return;
        if (item.act || item.page) {
            root.cue("select");
            root.flashed(item.key);
        }
        if (item.page) {
            root.pageWanted(item.page);
            root.hide();
            return;
        }
        if (!item.act)
            return;
        const key = item.key;
        if (key === "network")
            Network.setEnabled(!Network.enabled);
        else if (key === "bluetooth")
            Bluetooth.setEnabled(!Bluetooth.enabled);
        else if (key === "sound")
            Audio.toggleMute();
        else if (key === "microphone")
            Audio.toggleSourceMute();
        else if (key === "power")
            PowerProfile.set(PowerProfile.choices[(PowerProfile.choices.indexOf(PowerProfile.profile) + 1) % PowerProfile.choices.length]);
        else if (key === "quiet")
            Notifications.setQuiet(!Notifications.quiet, "");
        else if (key === "dark")
            DarkMode.choose(Appearance.light ? "dark" : "light");
        else if (key === "awake")
            Idle.awake = !Idle.awake;
        else if (key === "vpn")
            Tunnels.setFirst(!Tunnels.anyOn);
        else if (key === "record")
            root.record();
        else if (key.startsWith("wifi:") && !item.ref.connected)
            Network.join(item.ref, "");
        else if (key.startsWith("bt:"))
            Bluetooth.toggleDevice(item.ref);
        else if (key.startsWith("out:"))
            Audio.setSink(item.ref);
        else if (key.startsWith("in:"))
            Audio.setSource(item.ref);
        else if (key.startsWith("profile:"))
            PowerProfile.set(item.ref);
    }

    function record(): void {
        if (ScreenRecorder.recording) {
            ScreenRecorder.stop();
            return;
        }
        if (ScreenRecorder.busy)
            return;
        const screen = root.QsWindow.window?.screen?.name ?? "";
        root.hide();
        ScreenRecorder.start("screen", false, screen, "");
    }

    readonly property real warmthLevel: Display.kelvin > 0 ? Geo.fromLevel(Display.kelvin, Display.neutral, Display.warmest) : 0

    readonly property var appLevels: !root.appsOpen ? [] : [Audio.source ? {
            key: "mic",
            icon: Audio.sourceMuted ? "mic_off" : "mic",
            label: Audio.deviceLabel(Audio.source),
            value: Geo.clamp(Audio.sourceVolume, 0, 1),
            reading: root.percent(Audio.sourceVolume, Audio.sourceMuted),
            step: root.step,
            unity: 0
        } : null].concat(root.soundApps.map(app => ({
                key: `app:${app.key}`,
                icon: "music_note",
                mark: root.appIcon(app),
                label: app.display,
                value: Geo.clamp(Mixer.volumeOf(app), 0, 1),
                reading: root.percent(Mixer.volumeOf(app), Mixer.mutedOf(app)),
                step: root.step,
                unity: 0,
                ref: app
            }))).filter(level => level !== null)

    readonly property var levels: root.appsOpen ? root.appLevels : QuickSet.arrange([{
            key: "warmth",
            control: "nightlight",
            icon: "nightlight",
            label: "Warmth",
            value: root.warmthLevel,
            reading: Display.kelvin > 0 ? `${Display.kelvin}K` : "Off",
            step: 1 / 20,
            unity: 0
        }, Audio.sink ? {
            key: "volume",
            icon: Audio.icon(Audio.volume, Audio.muted),
            label: "Volume",
            value: Geo.fromLevel(Audio.volume, 0, Audio.maxVolume),
            reading: Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`,
            step: root.step / Math.max(0.01, Audio.maxVolume),
            unity: Audio.maxVolume > 1 ? 1 / Audio.maxVolume : 0
        } : null].filter(level => level !== null))

    function setLevel(key: string, value: real): void {
        const v = Math.max(0, Math.min(1, value));
        if (key === "mic")
            Audio.setSourceVolume(v);
        else if (key.startsWith("app:"))
            Mixer.setVolume(root.levels.find(level => level.key === key)?.ref ?? null, v);
        else if (key === "volume")
            Audio.setVolume(Geo.toLevel(v, 0, Audio.maxVolume));
        else if (key === "warmth")
            Display.setWarmth(v < 0.02 ? 0 : Math.round(Geo.toLevel(v, Display.neutral, Display.warmest)));
    }

    property bool open: false
    property real originY: root.height / 2
    property var path: []
    property int hoverLevel: 0
    property int hover: -1
    property int band: -1
    property bool locked: false
    property real lockPhi: 0
    property real lockFrom: -1
    property real lockStart: 0
    property bool pressing: false
    property bool wandered: false
    property bool edgePress: false
    property string gesture: ""
    property int pressedLevel: -1
    property int pressedIndex: -1
    property var growths: []
    property string focusKey: ""
    property string fadingKey: ""

    readonly property bool active: root.open || bloom.value > 0.001

    readonly property Item maskItem: stage
    readonly property Item grabItem: rail

    readonly property real fullSpan: Geo.radians(Geo.spanFor(root.items.length, false))
    readonly property real span: root.fullSpan * (0.55 + 0.45 * Math.max(0, bloom.value))
    readonly property real spread: 0.6 + 0.4 * bloom.value

    function growOf(level: int, index: int): real {
        const key = `${level}:${index}`;
        const g = key === root.focusKey ? growIn.value : key === root.fadingKey ? growOut.value : 0;
        return root.path.length > level && root.path[level].opener === index ? Math.max(g, 1) : g;
    }

    function weigh(level: int, count: int): var {
        const out = [];
        for (let i = 0; i < count; i++)
            out.push(1 + 0.32 * root.growOf(level, i));
        return out;
    }

    function spreadOver(even: var, weights: var): var {
        if (!even.length)
            return [];
        const from = even[0].from;
        const to = even[even.length - 1].to;
        const centre = (from + to) / 2;
        return Geo.layout(weights, to - from).map(slice => ({
                    from: slice.from + centre,
                    to: slice.to + centre,
                    mid: slice.mid + centre
                }));
    }

    readonly property var evenSlices: Geo.layout(root.items.map(() => 1), root.span)
    readonly property var slices: Geo.layout(root.weigh(0, root.items.length), root.span)
    readonly property real handle: Math.max(3, Math.round(4 * root.unit))
    readonly property real handleGap: root.handle / 2 + 6 * root.unit
    property var shownValues: []

    readonly property var bandArcs: {
        const mid = root.bandInner + root.bandWidth / 2;
        if (!root.appsOpen)
            return Geo.bands(root.levels.length, root.span, root.gap, mid, root.handleGap);
        const room = Geo.roomAt(root.originY, 0, root.height, root.bandReach, root.margin);
        const span = Math.min(room.up + room.down, Math.max(root.span, root.levels.length * root.slotLength * 1.4 / mid));
        const centre = Geo.clamp(0, span / 2 - room.up, room.down - span / 2);
        return Geo.bands(root.levels.length, span, root.gap, mid, root.handleGap).map(b => ({
                    from: b.from + centre,
                    to: b.to + centre,
                    top: b.top + centre,
                    bottom: b.bottom + centre,
                    high: b.high + centre,
                    low: b.low + centre
                }));
    }

    function piecesOf(i: int): var {
        const t = root.tracks[i];
        if (!t)
            return {
                track: "",
                fill: ""
            };
        const middle = (t.inner + t.outer) / 2;
        const split = root.handleGap / Math.max(1, middle);
        const value = root.shownValues[i] ?? 0;
        const thumb = Geo.valueAngle(value, t.arc);
        const half = (t.outer - t.inner) / 2;
        const nick = 4 * root.unit;
        const filled = Geo.clamp(value * 40, 0, 1);
        const empty = Geo.clamp((1 - value) * 40, 0, 1);
        const trackEnd = (thumb - split) * filled + t.to * (1 - filled);
        const fillStart = (thumb + split) * empty + t.from * (1 - empty);
        return {
            track: trackEnd - t.from > 0.002 ? Geo.segmentPath(root.centreX, root.centreY, -1, t.inner, t.outer, t.from, trackEnd, half, nick + (half - nick) * (1 - filled)) : "",
            fill: t.to - fillStart > 0.002 ? Geo.segmentPath(root.centreX, root.centreY, -1, t.inner, t.outer, fillStart, t.to, nick + (half - nick) * (1 - empty), half) : ""
        };
    }

    function boundsOf(level: int): var {
        return level === 0 ? {
            inner: root.hole,
            outer: root.ring
        } : Geo.ringBounds(level, root.ring, root.ringGap, root.thick);
    }

    readonly property var rings: {
        const out = [];
        let parentSlices = root.evenSlices;
        for (let k = 0; k < root.path.length; k++) {
            const level = k + 1;
            const bounds = root.boundsOf(level);
            const mid = (bounds.inner + bounds.outer) / 2;
            const slot = root.slotLength / mid;
            const room = Geo.roomAt(root.originY, 0, root.height, bounds.outer, root.margin);
            const list = root.fit(root.childrenOf(root.path[k].key), Geo.ringCapacity(room.up, room.down, slot));
            const opener = parentSlices[root.path[k].opener];
            const even = Geo.ringLayout(list.length, opener ? opener.mid : 0, slot, room.up, room.down);
            out.push({
                level: level,
                inner: bounds.inner,
                outer: bounds.outer,
                items: list,
                slices: root.spreadOver(even, root.weigh(level, list.length))
            });
            parentSlices = even;
        }
        return out;
    }

    function itemsOf(level: int): var {
        return level === 0 ? root.items : root.rings[level - 1]?.items ?? [];
    }

    function slicesOf(level: int): var {
        return level === 0 ? root.slices : root.rings[level - 1]?.slices ?? [];
    }

    readonly property real reachNow: Math.max(root.bandReach, root.path.length ? root.boundsOf(root.path.length).outer + root.push : 0)

    readonly property real centreX: stage.width
    readonly property real centreY: root.reachNow + root.pad

    function lift(level: int, index: int): real {
        return level === root.path.length ? root.push * root.growOf(level, index) : 0;
    }

    readonly property var wedges: root.slices.map((slice, i) => ({
                cx: root.centreX,
                cy: root.centreY,
                from: slice.from,
                to: slice.to,
                mid: slice.mid,
                inner: root.hole * root.spread,
                outer: (root.ring + root.lift(0, i)) * root.spread,
                corner: root.corner
            }))

    readonly property var cells: {
        const out = [];
        for (const r of root.rings) {
            const scale = r.level === root.path.length ? 0.85 + 0.15 * ringIn.value : 1;
            r.slices.forEach((slice, i) => out.push({
                        level: r.level,
                        index: i,
                        item: r.items[i],
                        cx: root.centreX,
                        cy: root.centreY,
                        from: slice.from,
                        to: slice.to,
                        mid: slice.mid,
                        inner: r.inner * scale,
                        outer: (r.outer + root.lift(r.level, i)) * scale,
                        corner: root.corner * 0.8
                    }));
        }
        return out;
    }

    readonly property var tracks: root.bandArcs.map((arc, i) => ({
                from: arc.top,
                to: arc.bottom,
                arc: arc,
                inner: root.bandInner * root.spread,
                outer: (root.bandInner + root.bandWidth + (root.growths[i] ?? 0)) * root.spread
            }))

    readonly property var pillFocus: {
        if (root.band >= 0 && root.locked) {
            const t = root.tracks[root.band];
            return t ? {
                key: `band:${root.band}`,
                phi: Geo.valueAngle(root.levels[root.band]?.value ?? 0, t.arc)
            } : null;
        }
        const list = root.slicesOf(root.hoverLevel);
        const item = root.itemsOf(root.hoverLevel)[root.hover];
        const width = list.length ? (list[list.length - 1].to - list[0].from) / list.length : 0;
        return list.length && item ? {
            key: `${root.hoverLevel}:${item.key}`,
            phi: list[0].from + (root.hover + 0.5) * width,
            ring: !!item.ring && !(root.path.length > root.hoverLevel && root.path[root.hoverLevel].opener === root.hover),
            level: root.hoverLevel
        } : null;
    }

    readonly property var pillObstacles: {
        const out = [{
                inner: root.hole,
                outer: root.ring + root.push,
                from: -root.fullSpan / 2,
                to: root.fullSpan / 2
            }];
        if (root.bandsShown && root.bandArcs.length)
            out.push({
                inner: root.bandInner,
                outer: root.bandInner + root.bandWidth + root.growth,
                from: root.bandArcs[0].top,
                to: root.bandArcs[root.bandArcs.length - 1].bottom
            });
        root.rings.forEach(r => {
            if (r.slices.length)
                out.push({
                    inner: r.inner,
                    outer: r.outer + root.push,
                    from: -Math.PI / 2,
                    to: Math.PI / 2
                });
        });
        const f = root.pillFocus;
        if (f?.ring) {
            const next = root.boundsOf(f.level + 1);
            out.push({
                inner: next.inner,
                outer: next.outer + root.push,
                from: -Math.PI / 2,
                to: Math.PI / 2
            });
        }
        return out;
    }

    readonly property bool bandsShown: root.path.length === 0 || root.appsOpen
    readonly property string bandSet: root.appsOpen ? "apps" : "top"

    onBandSetChanged: bandFade.value = 0

    readonly property string outline: root.wedges.map(w => Geo.wedgePath(w.cx, w.cy, -1, w.inner, w.outer, w.from, w.to, root.gap, w.corner, undefined, Appearance.rounding.power)).concat(root.cells.map(c => Geo.wedgePath(c.cx, c.cy, -1, c.inner, c.outer, c.from, c.to, root.gap, c.corner, undefined, Appearance.rounding.power))).concat(root.bandsShown ? root.tracks.map((t, i) => {
            const pieces = root.piecesOf(i);
            return `${pieces.track} ${pieces.fill}`;
        }) : []).join(" ")

    property int known: 0

    function resize(): void {
        if (root.known === root.items.length)
            return;
        root.known = root.items.length;
        root.closeTo(0);
        root.hover = -1;
        root.focusKey = "";
        root.fadingKey = "";
    }

    onItemsChanged: Qt.callLater(root.resize)

    function setFocus(key: string): void {
        if (key === root.focusKey)
            return;
        root.fadingKey = root.focusKey;
        growOut.value = growIn.value;
        growOut.velocity = 0;
        root.focusKey = key;
        growIn.value = 0;
        growIn.velocity = 0;
    }

    onHoverChanged: root.setFocus(root.hover >= 0 && !root.locked ? `${root.hoverLevel}:${root.hover}` : "")
    onHoverLevelChanged: root.setFocus(root.hover >= 0 && !root.locked ? `${root.hoverLevel}:${root.hover}` : "")
    onLockedChanged: root.setFocus(root.hover >= 0 && !root.locked ? `${root.hoverLevel}:${root.hover}` : "")

    function hitAt(p: var): var {
        const open = root.path.length;
        const bounds = [root.boundsOf(0)].concat(root.rings.map(r => ({
                    inner: r.inner,
                    outer: r.outer
                })));
        const reach = open === 0 && root.bandsShown && root.levels.length > 0 ? root.bandInner - root.ring : root.ringGap / 2 + root.push;
        const level = Geo.hitLevel(p.r, bounds, open, root.ringGap / 2, reach);
        return {
            level: level < 0 ? root.hoverLevel : level,
            index: level < 0 ? -1 : Geo.sliceAt(p.phi, root.slicesOf(level))
        };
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

    function closeTo(depth: int): void {
        if (root.path.length <= depth)
            return;
        const key = `${depth}:${root.path[depth].opener}`;
        if (key !== root.focusKey) {
            root.fadingKey = key;
            growOut.value = 1;
            growOut.velocity = 0;
        }
        root.path = root.path.slice(0, depth);
    }

    function openRing(key: string, opener: int): void {
        root.path = root.path.concat([
            {
                key: key,
                opener: opener
            }
        ]);
        root.band = -1;
        ringIn.value = 0;
        ringIn.velocity = 0;
        root.cue("ring");
    }

    function openAt(y: real): void {
        if (!root.engaged)
            return;
        if (!root.open) {
            root.originY = Geo.originY(y, 0, root.height, root.bandReach, root.fullSpan, root.pillHeight + root.pillGap, root.margin);
            root.stepAt = -1;
            root.cue("open");
        }
        root.open = true;
        grace.stop();
    }

    function hide(): void {
        root.open = root.held && root.engaged;
        root.pressing = false;
        root.locked = false;
        root.lockFrom = -1;
        root.gesture = "";
        root.hover = -1;
        root.hoverLevel = 0;
        root.band = -1;
        root.pending = null;
        settle.stop();
        root.closeTo(0);
    }

    function polarOf(x: real, y: real): var {
        return Geo.polar(x - root.width, y - root.originY, -1);
    }

    function levelValue(index: int, phi: real): void {
        const level = root.levels[index];
        if (!level)
            return;
        const at = Geo.bandValue(phi, root.bandArcs[index]);
        root.moveLevel(level, root.lockFrom >= 0 ? root.lockStart + at - root.lockFrom : at);
    }

    property string stepKey: ""
    property int stepAt: -1
    property double tickedAt: 0

    function moveLevel(level: var, value: real): void {
        const v = Math.max(0, Math.min(1, value));
        const steps = Math.max(1, Math.round(1 / Math.max(0.001, level.step)));
        const index = Math.round(v * steps);
        const before = root.stepKey === level.key ? root.stepAt : -1;
        root.stepKey = level.key;
        root.stepAt = index;
        root.setLevel(level.key, v);
        if (before < 0 || before === index)
            return;
        const unity = level.unity > 0 ? Math.round(level.unity * steps) : -1;
        if (index === 0 || index === steps || (unity > 0 && (before < unity) !== (index < unity))) {
            root.cue("edge");
        } else if (Date.now() - root.tickedAt >= 50) {
            root.tickedAt = Date.now();
            root.cue(`tick${Math.max(0, Math.min(4, Math.round(v * 4)))}`);
        }
    }

    readonly property bool sounding: Config.values.arc.sounds !== false

    function cue(name: string): void {
        if (!root.sounding)
            return;
        sounds.item?.play(name);
    }

    function midOf(level: int): real {
        const b = root.boundsOf(level);
        return (b.inner + b.outer) / 2;
    }

    property var pending: null
    property bool settling: false

    function leaves(hit: var): bool {
        if (root.path.length === 0)
            return false;
        if (hit === -1)
            return true;
        return hit.index >= 0 && hit.level < root.path.length && root.path[hit.level].opener !== hit.index;
    }

    function holdBack(hit: var, x: real, y: real): bool {
        if (root.settling || !root.leaves(hit)) {
            root.pending = null;
            settle.stop();
            return false;
        }
        const target = hit === -1 ? "centre" : `${hit.level}:${hit.index}`;
        if (root.pending?.target !== target)
            settle.restart();
        root.pending = {
            target: target,
            x: x,
            y: y
        };
        return true;
    }

    property real trailX: 0
    property real trailY: 0

    function flickOut(p: var, x: real, y: real): void {
        const dx = x - root.trailX;
        const dy = y - root.trailY;
        const moved = Math.hypot(dx, dy);
        if (moved < 6 * root.unit)
            return;
        root.trailX = x;
        root.trailY = y;
        const level = root.hoverLevel;
        const item = root.itemsOf(level)[root.hover];
        if (root.pressing || root.locked || !item?.ring || level !== root.path.length || p.r < root.boundsOf(level).outer + root.push)
            return;
        const list = root.slicesOf(level);
        const width = (list[list.length - 1].to - list[0].from) / list.length;
        const out = Geo.along(list[0].from + (root.hover + 0.5) * width, -1);
        if ((dx * out.x + dy * out.y) / moved < Math.cos(Geo.radians(15)))
            return;
        linger.stop();
        root.closeTo(level);
        root.openRing(item.key, root.hover);
    }

    function track(x: real, y: real): void {
        if (!root.open)
            return;
        const p = root.polarOf(x, y);
        root.flickOut(p, x, y);
        if (p.r >= root.deadZone && root.pressing)
            root.wandered = true;
        if (root.locked) {
            const b = root.pressing ? root.band : Geo.bandAt(p.phi, root.bandArcs);
            if (p.r < root.bandInner - Math.round(21 * root.unit) || b < 0 || !root.pressing && p.r > root.bandReach + root.reachOut) {
                root.locked = false;
                root.lockFrom = -1;
                root.band = -1;
            } else {
                if (b !== root.band) {
                    root.band = b;
                    root.lockPhi = p.phi;
                }
                if (root.pressing)
                    root.levelValue(root.band, p.phi);
                return;
            }
        }
        if (!root.pressing && root.holdBack(p.r < root.deadZone ? -1 : root.hitAt(p), x, y))
            return;
        if (p.r < root.deadZone) {
            if (root.hover >= 0 || root.path.length > 0)
                root.cue("cancel");
            root.closeTo(0);
            root.hoverLevel = 0;
            root.hover = -1;
            root.band = -1;
            return;
        }
        while (root.pressing && root.path.length > 0 && p.r < root.midOf(root.path.length - 1) - root.reachOut)
            root.closeTo(root.path.length - 1);
        let level = root.hoverLevel;
        let index = -1;
        if (root.pressing) {
            const bounds = [root.boundsOf(0)].concat(root.rings.map(r => ({
                    inner: r.inner,
                    outer: r.outer
                })));
            level = Geo.levelAt(p.r, bounds, root.path.length, 3 * root.unit);
            index = Geo.sliceAt(p.phi, root.slicesOf(level));
        } else {
            const hit = root.hitAt(p);
            level = hit.level;
            index = hit.index;
        }
        if (index >= 0 && level < root.path.length && root.path[level].opener !== index)
            root.closeTo(level);
        if (level !== root.hoverLevel || index !== root.hover) {
            root.cue("hover");
            linger.restart();
        }
        root.hoverLevel = level;
        root.hover = index;
        if (root.bandsShown && p.r >= (root.gesture === "drag" ? root.bandInner : root.engageAt) && root.levels.length > 0) {
            const b = Geo.bandAt(p.phi, root.bandArcs);
            if (root.band !== b) {
                root.band = b;
                root.lockPhi = p.phi;
            }
            if (b >= 0 && Math.abs(p.phi - root.lockPhi) * p.r >= root.lockTravel) {
                root.locked = true;
                root.hover = -1;
                if (root.pressing && root.gesture === "drag") {
                    root.lockStart = root.levels[b].value;
                    root.lockFrom = Geo.bandValue(root.lockPhi, root.bandArcs[b]);
                }
                if (root.pressing)
                    root.levelValue(b, p.phi);
                return;
            }
        } else {
            root.band = -1;
        }
        const item = root.itemsOf(level)[index];
        const bandRoom = root.levels.length === 0 ? 0 : root.gesture === "drag" ? root.bandInner - root.ring : root.bandReach - root.ring + 4 * root.unit;
        const beyond = root.boundsOf(level).outer + (level === 0 ? bandRoom : root.reachOut);
        if (root.pressing && item?.ring && level === root.path.length && p.r > beyond)
            root.openRing(item.key, index);
    }

    function press(x: real, y: real, fromEdge: bool): void {
        if (!root.open)
            root.openAt(y);
        const p = root.polarOf(x, y);
        root.pressing = true;
        root.edgePress = fromEdge;
        root.wandered = false;
        root.lockFrom = -1;
        root.committed();
        if (!fromEdge && root.bandsShown && p.r >= root.bandInner * 0.98 && p.r <= root.bandReach + root.growth && root.levels.length > 0) {
            root.band = Geo.bandAt(p.phi, root.bandArcs);
            root.locked = true;
            root.hover = -1;
            root.gesture = "band";
            root.levelValue(root.band, p.phi);
            return;
        }
        root.track(x, y);
        if (fromEdge || p.r < root.deadZone) {
            root.gesture = "drag";
        } else if (root.locked) {
            root.gesture = "band";
            root.levelValue(root.band, p.phi);
        } else {
            root.gesture = "slice";
            root.pressedLevel = root.hoverLevel;
            root.pressedIndex = root.hover;
        }
    }

    function pressSlice(level: int, index: int): void {
        const item = root.itemsOf(level)[index];
        if (!item)
            return;
        if (item.act || item.page) {
            root.tap(item);
        } else if (item.ring) {
            root.closeTo(level);
            root.openRing(item.key, index);
        }
    }

    function release(x: real, y: real): void {
        root.track(x, y);
        const gesture = root.gesture;
        const level = root.hoverLevel;
        const item = root.itemsOf(level)[root.hover];
        const wasLocked = root.locked;
        root.pressing = false;
        root.gesture = "";
        root.lockFrom = -1;
        if (gesture === "band") {
            root.locked = false;
            root.band = -1;
        } else if (gesture === "drag" && !root.wandered && !wasLocked && root.polarOf(x, y).r < root.deadZone && !root.edgePress) {
            root.cue("cancel");
            root.hide();
        } else if (gesture === "drag" && root.wandered) {
            if (!wasLocked && item && (item.act || item.page))
                root.tap(item);
            else if (!wasLocked)
                root.cue("cancel");
            root.hide();
        } else if (gesture === "slice" && item && level === root.pressedLevel && root.hover === root.pressedIndex) {
            root.pressSlice(level, root.hover);
        }
        root.pressedLevel = -1;
        root.pressedIndex = -1;
    }

    function secondary(x: real, y: real): void {
        root.settling = true;
        root.track(x, y);
        root.settling = false;
        const item = root.itemsOf(root.hoverLevel)[root.hover];
        if (!item)
            return;
        const page = item.page ?? root.childrenOf(item.key).find(child => child?.page)?.page;
        if (page) {
            root.cue("select");
            root.pageWanted(page);
            root.hide();
        } else if (item.ring) {
            root.closeTo(root.hoverLevel);
            root.openRing(item.key, root.hover);
        } else {
            root.tap(item);
        }
    }

    function nudge(wheel: var): void {
        const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
        const natural = wheel.inverted || (touchpad ? Compositor.naturalScrollTouchpad : Compositor.naturalScrollMouse);
        const notches = wheel.angleDelta.y / 120 * (natural ? -1 : 1);
        const level = root.open && root.band >= 0 ? root.levels[root.band] : null;
        const item = root.open && root.hover >= 0 ? root.itemsOf(root.hoverLevel)[root.hover] : null;
        if (level)
            root.moveLevel(level, level.value + notches * level.step);
        else if (item?.key === "microphone")
            Audio.setSourceVolume(Math.max(0, Audio.sourceVolume + notches * root.step));
        else
            Audio.setVolume(Audio.volume + notches * root.step);
    }

    Loader {
        id: sounds

        active: root.engaged && Config.values.arc.sounds !== false
        source: Qt.resolvedUrl("ArcSounds.qml")
    }

    Spring {
        id: bloom

        target: root.open ? 1 : 0
        stiffness: root.open ? 700 : 1400
        damping: Geo.dampingFor(bloom.stiffness, root.open ? 0.72 : 1)
        epsilon: 0.001
    }

    Spring {
        id: growIn

        target: 1
        value: 1
        stiffness: 800
        damping: Geo.dampingFor(800, 0.62)
        epsilon: 0.001
    }

    Spring {
        id: growOut

        target: 0
        stiffness: 1400
        damping: Geo.dampingFor(1400, 1)
        epsilon: 0.001
    }

    Spring {
        id: ringIn

        target: 1
        value: 1
        stiffness: 1400
        damping: Geo.dampingFor(1400, 0.9)
        epsilon: 0.001
    }

    Follow {
        id: bandFade

        target: root.bandsShown ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.01
    }

    Timer {
        id: settle

        interval: 220
        onTriggered: {
            const at = root.pending;
            root.pending = null;
            if (!at || !root.open || root.pressing)
                return;
            root.settling = true;
            root.track(at.x, at.y);
            root.settling = false;
        }
    }

    Timer {
        id: linger

        interval: 380
        onTriggered: {
            const item = root.itemsOf(root.hoverLevel)[root.hover];
            if (!root.open || root.pressing || root.locked || !item?.ring || root.path.length > root.hoverLevel && root.path[root.hoverLevel].opener === root.hover)
                return;
            root.closeTo(root.hoverLevel);
            root.openRing(item.key, root.hover);
        }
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
        kinds: ["volume"]
    }

    MouseArea {
        id: rail

        Accessible.role: Accessible.Button
        Accessible.name: "Arc"
        Accessible.onPressAction: if (rail.enabled) {
            root.committed();
            root.openAt(rail.y + rail.height / 2);
        }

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

    component Wedge: Item {
        id: wedge

        Accessible.ignored: !wedge.item
        Accessible.role: Accessible.Button
        Accessible.name: wedge.item?.label ?? ""
        Accessible.description: wedge.item?.detail ?? ""
        Accessible.checked: wedge.on

        property var cell: null
        property var item: null
        property bool hovered: false
        property bool opened: false
        property bool dimmed: false
        property real iconScale: 1.3

        readonly property bool on: wedge.item?.on ?? false
        readonly property var inside: wedge.cell ? Geo.along(wedge.cell.mid, -1) : ({
                x: 0,
                y: 0
            })
        readonly property real faded: fade.value
        readonly property real middle: wedge.cell ? (wedge.cell.inner + wedge.cell.outer) / 2 : 0
        readonly property var spot: wedge.cell ? Geo.along(wedge.cell.mid, -1) : ({
                x: 0,
                y: 0
            })

        anchors.fill: parent
        opacity: fade.value

        Follow {
            id: fade

            target: wedge.dimmed ? 0.38 : 1
            speed: Appearance.animation.revealSpeed
            epsilon: 0.005
            startsAtTarget: true
        }

        Follow {
            id: lift

            target: wedge.hovered ? 1.12 : 1
            speed: Appearance.animation.revealSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        Follow {
            id: flash

            target: 0
            speed: Appearance.animation.revealSpeed * 0.6
            epsilon: 0.005
        }

        Connections {
            target: root

            function onFlashed(key: string): void {
                if (wedge.item?.key === key)
                    flash.value = 1;
            }
        }

        FollowColour {
            id: tone

            target: wedge.on ? Appearance.withAlpha(Appearance.colour.chosen, wedge.hovered || wedge.opened ? 0.62 : 0.5) : Appearance.withAlpha(Appearance.colour.text, wedge.hovered || wedge.opened ? 0.16 : 0.07)
            speed: Appearance.animation.revealSpeed
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: !!wedge.cell

            ShapePath {
                strokeColor: Appearance.withAlpha(wedge.on ? Appearance.colour.chosen : Appearance.colour.text, wedge.hovered ? 0.45 : 0.22)
                strokeWidth: 1
                fillGradient: LinearGradient {
                    x1: (wedge.cell?.cx ?? 0) + wedge.inside.x * (wedge.cell?.inner ?? 0)
                    y1: (wedge.cell?.cy ?? 0) + wedge.inside.y * (wedge.cell?.inner ?? 0)
                    x2: (wedge.cell?.cx ?? 0) + wedge.inside.x * (wedge.cell?.outer ?? 0)
                    y2: (wedge.cell?.cy ?? 0) + wedge.inside.y * (wedge.cell?.outer ?? 0)

                    GradientStop {
                        position: 0
                        color: tone.value
                    }

                    GradientStop {
                        position: 1
                        color: Appearance.withAlpha(Appearance.blend(tone.value, "white", 0.25), tone.value.a + 0.04)
                    }
                }

                PathSvg {
                    path: wedge.cell ? Geo.wedgePath(wedge.cell.cx, wedge.cell.cy, -1, wedge.cell.inner, wedge.cell.outer, wedge.cell.from, wedge.cell.to, root.gap, wedge.cell.corner, undefined, Appearance.rounding.power) : ""
                }
            }

            ShapePath {
                fillColor: Appearance.withAlpha(wedge.on ? Appearance.colour.onChosen : Appearance.colour.text, 0.4 * flash.value)
                strokeWidth: 0
                strokeColor: "transparent"

                PathSvg {
                    path: wedge.cell && flash.value > 0.01 ? Geo.wedgePath(wedge.cell.cx, wedge.cell.cy, -1, wedge.cell.inner, wedge.cell.outer, wedge.cell.from, wedge.cell.to, root.gap, wedge.cell.corner, undefined, Appearance.rounding.power) : ""
                }
            }
        }

        Icon {
            x: Math.round((wedge.cell?.cx ?? 0) + wedge.spot.x * wedge.middle - width / 2)
            y: Math.round((wedge.cell?.cy ?? 0) + wedge.spot.y * wedge.middle - height / 2)
            size: Math.round(Appearance.font.iconSize * root.size * wedge.iconScale)
            name: wedge.item?.icon ?? ""
            fill: wedge.on ? 1 : 0
            color: Appearance.colour.text
            scale: lift.value
        }

        Icon {
            readonly property real at: wedge.cell ? wedge.cell.outer - 9 * root.unit : 0

            x: (wedge.cell?.cx ?? 0) + wedge.spot.x * at - width / 2
            y: (wedge.cell?.cy ?? 0) + wedge.spot.y * at - height / 2
            visible: !!wedge.item?.ring && !wedge.opened
            size: Math.round(Appearance.font.iconSize * root.size * 0.6)
            name: "chevron_left"
            rotation: -(wedge.cell?.mid ?? 0) * 180 / Math.PI
            color: Appearance.colour.textDim
        }
    }

    Item {
        id: stage

        x: root.width - stage.width
        y: root.originY - root.centreY
        width: root.reachNow + root.pad
        height: (root.reachNow + root.pad) * 2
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
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 0.4
            }

            GlassPanel {
                anchors.fill: parent
                radius: 0
                raise: 1
            }
        }

        Repeater {
            model: root.items.length

            delegate: Wedge {
                id: slice

                Accessible.onPressAction: if (root.open)
                    root.pressSlice(0, slice.index)

                required property int index

                readonly property bool here: root.hoverLevel === 0 && root.hover === slice.index && !root.locked

                cell: root.wedges[slice.index] ?? null
                item: root.items[slice.index] ?? null
                hovered: slice.here
                opened: root.path.length > 0 && root.path[0].opener === slice.index
                dimmed: root.locked || root.path.length > 0 && !slice.opened
            }
        }

        Repeater {
            model: root.cells.length

            delegate: Wedge {
                id: cellWedge

                Accessible.onPressAction: if (root.open && cellWedge.spec)
                    root.pressSlice(cellWedge.spec.level, cellWedge.spec.index)

                required property int index

                readonly property var spec: root.cells[cellWedge.index] ?? null

                cell: cellWedge.spec
                item: cellWedge.spec?.item ?? null
                iconScale: 1.15
                hovered: !!cellWedge.spec && root.hoverLevel === cellWedge.spec.level && root.hover === cellWedge.spec.index
                opened: !!cellWedge.spec && root.path.length > cellWedge.spec.level && root.path[cellWedge.spec.level].opener === cellWedge.spec.index
                dimmed: !!cellWedge.spec && root.path.length > cellWedge.spec.level && !cellWedge.opened
                opacity: cellWedge.faded * (cellWedge.spec?.level === root.path.length ? ringIn.value : 1)
            }
        }

        Repeater {
            model: root.levels.length

            delegate: Item {
                id: band

                required property int index

                readonly property var level: root.levels[band.index] ?? null
                readonly property var arc: root.tracks[band.index] ?? null
                readonly property bool lit: root.band === band.index && root.locked
                readonly property real middle: band.arc ? (band.arc.inner + band.arc.outer) / 2 : 0
                readonly property real thumb: band.arc ? Geo.valueAngle(shown.value, band.arc.arc) : 0
                readonly property var thumbDir: Geo.along(band.thumb, -1)
                readonly property real capAngle: band.arc ? (band.arc.outer - band.arc.inner) / 2 / Math.max(1, band.middle) : 0
                readonly property real half: band.arc ? (band.arc.outer - band.arc.inner) / 2 : 0
                readonly property real nick: 4 * root.unit
                readonly property real split: root.handleGap / Math.max(1, band.middle)
                readonly property var pieces: root.piecesOf(band.index)
                readonly property real unity: band.level?.unity ?? 0
                readonly property real unityAngle: band.arc && band.unity > 0 ? Geo.valueAngle(band.unity, band.arc.arc) : 0
                readonly property var unityDir: Geo.along(band.unityAngle, -1)
                readonly property bool over: band.unity > 0 && shown.value > band.unity + 0.002
                readonly property var iconDir: band.arc ? Geo.along(band.arc.to - (band.arc.outer - band.arc.inner) / 2 / Math.max(1, band.middle), -1) : ({
                        x: 0,
                        y: 0
                    })

                anchors.fill: parent
                opacity: bandFade.value
                visible: bandFade.value > 0.01

                Item {
                    id: treeSlider

                    property real value: 0
                    readonly property real from: 0
                    readonly property real to: 1
                    readonly property real stepSize: band.level?.step ?? 0.05

                    anchors.fill: parent

                    Accessible.ignored: !band.level
                    Accessible.role: Accessible.Slider
                    Accessible.name: band.level?.label ?? ""
                    Accessible.description: band.level?.reading ?? ""
                    Accessible.onIncreaseAction: treeSlider.adjust(1)
                    Accessible.onDecreaseAction: treeSlider.adjust(-1)

                    function adjust(steps: int): void {
                        if (root.open && band.level)
                            root.moveLevel(band.level, band.level.value + steps * treeSlider.stepSize);
                    }

                    onValueChanged: if (root.open && band.level && Math.abs(treeSlider.value - band.level.value) > 0.0001) {
                        root.moveLevel(band.level, treeSlider.value);
                        treeSlider.value = band.level.value;
                    }

                    Binding on value {
                        value: band.level?.value ?? 0
                    }
                }

                Spring {
                    id: shown

                    target: band.level?.value ?? 0
                    stiffness: 2400
                    damping: Geo.dampingFor(2400, 1)
                    epsilon: 0.001
                    onValueChanged: root.setAt("shownValues", band.index, shown.value, root.levels.length, 0)
                }

                Spring {
                    id: swell

                    target: band.lit && root.pressing ? root.growth : 0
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
                        fillColor: Appearance.withAlpha(Appearance.colour.text, band.lit ? 0.16 : 0.07)
                        strokeColor: Appearance.withAlpha(Appearance.colour.text, 0.22)
                        strokeWidth: 1

                        PathSvg {
                            path: band.pieces.track
                        }
                    }

                    ShapePath {
                        fillColor: Appearance.colour.warning
                        strokeWidth: 0
                        strokeColor: "transparent"

                        PathSvg {
                            path: band.over ? band.pieces.fill : ""
                        }
                    }

                    ShapePath {
                        fillColor: Appearance.colour.chosen
                        strokeWidth: 0
                        strokeColor: "transparent"

                        PathSvg {
                            path: !band.arc ? "" : band.over ? Geo.segmentPath(root.centreX, root.centreY, -1, band.arc.inner, band.arc.outer, band.unityAngle, band.arc.to, 0, band.half) : band.pieces.fill
                        }
                    }
                }

                SquircleRect {
                    readonly property var spot: Geo.along(band.arc ? band.arc.from + band.capAngle : 0, -1)

                    x: Math.round(root.centreX + spot.x * band.middle - width / 2)
                    y: Math.round(root.centreY + spot.y * band.middle - height / 2)
                    width: Math.round(5 * root.unit)
                    height: width
                    pill: "object"
                    color: Appearance.colour.chosen
                    visible: !!band.arc && band.thumb - band.split - band.arc.from > band.capAngle * 2.2
                }

                SquircleRect {
                    x: Math.round(root.centreX + band.unityDir.x * band.middle - width / 2)
                    y: Math.round(root.centreY + band.unityDir.y * band.middle - height / 2)
                    width: Math.round(4 * root.unit)
                    height: width
                    pill: "object"
                    color: Appearance.colour.textFaint
                    visible: !!band.arc && band.unity > 0 && band.unity < 0.999 && !band.over && Math.abs(band.unityAngle - band.thumb) > band.split * 1.6
                }

                SquircleRect {
                    readonly property real length: band.arc ? band.arc.outer - band.arc.inner + 10 * root.unit : 0

                    x: root.centreX + band.thumbDir.x * band.middle - width / 2
                    y: root.centreY + band.thumbDir.y * band.middle - height / 2
                    width: length
                    height: root.handle
                    pill: "object"
                    color: band.over ? Appearance.colour.warning : Appearance.colour.chosen
                    rotation: Math.atan2(band.thumbDir.y, band.thumbDir.x) * 180 / Math.PI
                    opacity: Geo.clamp(Math.min(shown.value, 1 - shown.value) * 40, 0, 1)
                    visible: !!band.arc && opacity > 0.001
                }

                AppMark {
                    x: root.centreX + band.iconDir.x * band.middle - width / 2
                    y: root.centreY + band.iconDir.y * band.middle - height / 2
                    visible: !!band.level?.mark
                    size: Math.round(Appearance.font.iconSize * root.size * 1.35)
                    spec: band.level?.mark ?? ""
                    fallback: band.level?.icon ?? "music_note"
                    color: shown.value > 0.12 ? Appearance.colour.onChosen : Appearance.colour.text
                }

                Icon {
                    x: root.centreX + band.iconDir.x * band.middle - width / 2
                    y: root.centreY + band.iconDir.y * band.middle - height / 2
                    visible: !band.level?.mark
                    size: Math.round(Appearance.font.iconSize * root.size * 0.8)
                    name: band.level?.icon ?? ""
                    fill: 1
                    color: shown.value > 0.12 ? Appearance.colour.onChosen : Appearance.colour.text
                }
            }
        }

        MouseArea {
            id: zone

            Accessible.ignored: true

            anchors.fill: parent
            enabled: root.open
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.hover >= 0 || root.locked ? Qt.PointingHandCursor : Qt.ArrowCursor

            onPressed: mouse => {
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                if (mouse.button === Qt.RightButton)
                    root.secondary(at.x, at.y);
                else
                    root.press(at.x, at.y, false);
            }
            onPositionChanged: mouse => {
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                root.track(at.x, at.y);
            }
            onCanceled: root.hide()
            onReleased: mouse => {
                if (mouse.button !== Qt.LeftButton)
                    return;
                const at = zone.mapToItem(root, mouse.x, mouse.y);
                root.release(at.x, at.y);
            }
            onContainsMouseChanged: {
                if (zone.containsMouse)
                    grace.stop();
                else if (!root.pressing)
                    grace.restart();
            }
            onWheel: wheel => root.nudge(wheel)
        }
    }

    GlassPanel {
        id: pill

        readonly property var item: root.hover >= 0 && !root.locked ? root.itemsOf(root.hoverLevel)[root.hover] ?? null : null
        readonly property var level: root.band >= 0 && root.locked ? root.levels[root.band] : null
        readonly property string title: pill.level ? pill.level.label : pill.item ? pill.item.label : ""
        readonly property string note: pill.level ? pill.level.reading : pill.item ? pill.item.detail ?? "" : ""

        pill: "object"
        width: words.implicitWidth + Appearance.padding.large * 2 * root.size
        height: root.pillHeight
        readonly property var labelAim: root.pillFocus
        readonly property real labelPhi: pill.labelAim?.phi ?? 0
        readonly property real labelReach: pill.labelAim ? Geo.labelReach(pill.labelPhi, pill.width, pill.height, root.pillObstacles, root.gap, -1) : 0
        readonly property var labelToward: Geo.along(pill.labelPhi, -1)

        x: Geo.clamp(root.width + pill.labelToward.x * pill.labelReach - pill.width + pill.height / 2, root.margin, root.width - root.border - root.margin - pill.width)
        y: Geo.clamp(root.originY + pill.labelToward.y * pill.labelReach - pill.height / 2, root.margin, root.height - root.margin - pill.height)

        visible: root.open && pill.title !== ""
        opacity: stage.opacity

        Row {
            id: words

            anchors.centerIn: parent
            spacing: Appearance.padding.normal * root.size

            StyledText {
                Accessible.ignored: true

                font.pixelSize: Math.round(Appearance.font.size.small * root.size)
                text: pill.title
                color: Appearance.colour.text
            }

            StyledText {
                Accessible.ignored: true

                font.pixelSize: Math.round(Appearance.font.size.small * root.size)
                visible: pill.note !== ""
                text: pill.note
                color: pill.level && pill.level.unity > 0 && pill.level.value > pill.level.unity + 0.002 ? Appearance.colour.warning : Appearance.colour.textDim
            }
        }
    }
}
