pragma Singleton

import QtQuick
import Quickshell
import "scheme.js" as Scheme
import "files-zoom.js" as FilesZoom

Singleton {
    id: root

    readonly property var config: Config.values
    readonly property var chosenTheme: Themes.get(root.config.theme)

    readonly property string mode: Scheme.modeOf(root.config.colour.mode)

    property bool daylight: false

    readonly property bool light: Scheme.isLight(root.mode, root.daylight)

    readonly property bool oled: root.config.colour.oled === true && !root.light

    readonly property var theme: Scheme.dressed(root.chosenTheme, root.light, root.oled, root.config.colour.surface)

    readonly property real surfaceAlpha: root.oled ? 1 : root.config.material.surfaceAlpha

    readonly property bool follows: root.config.compositor.follow && Compositor.available && !root.config.edge.bare

    readonly property bool bare: root.config.edge.bare

    readonly property bool lessMotion: root.config.access.lessMotion

    property bool instant: false
    property int instantFrames: 0

    readonly property bool still: root.lessMotion || root.instant

    function instantly(): void {
        root.instantFrames = 0;
        root.instant = true;
    }

    readonly property FrameAnimation instantEnd: FrameAnimation {
        running: root.instant
        onTriggered: {
            root.instantFrames += 1;
            if (root.instantFrames >= 4)
                root.instant = false;
        }
    }

    readonly property real fontBase: root.config.access.largerText ? root.config.access.largerBase : root.config.font.base

    readonly property var labelAlphas: root.config.access.moreContrast ? root.config.access.contrastLabel : root.light ? root.config.material.lightLabel : root.config.material.label

    function tier(base: real, scale: var, i: int): real {
        return base * scale[Math.max(0, Math.min(i, scale.length - 1))];
    }

    function rampAt(i: real, alpha: real): color {
        const r = root.theme.ramp;
        const c = Math.max(0, Math.min(i, r.length - 1));
        const lo = Math.floor(c);
        const hi = Math.min(lo + 1, r.length - 1);
        return mix(r[lo], r[hi], c - lo, alpha);
    }

    function blend(a: color, b: color, t: real): color {
        const k = Math.max(0, Math.min(1, t));
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k);
    }

    function withAlpha(c: color, alpha: real): color {
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function saturate(c: color, level: int): color {
        const h = c.hslHue < 0 ? 0 : c.hslHue;
        const step = Math.max(1, Math.min(4, level)) - 1;
        const sLift = [0.55, 0.82, 1.0, 1.0][step];
        const lDrop = [0.03, 0.06, 0.09, 0.13][step];
        const s = Math.min(1.0, c.hslSaturation + (1.0 - c.hslSaturation) * sLift);
        const l = Math.max(0.46, c.hslLightness - lDrop);
        return Qt.hsla(h, s, l, 1.0);
    }

    function rgb(r: real, g: real, b: real): color {
        return Qt.rgba(r, g, b, 1);
    }

    function grey(level: real): color {
        return Qt.rgba(level, level, level, 1);
    }

    function hsl(hue: real, saturation: real, lightness: real): color {
        return Qt.hsla(hue, saturation, lightness, 1);
    }

    function shade(c: color, tier: int): color {
        const w = root.labelAlphas;
        return Qt.rgba(c.r, c.g, c.b, w[Math.max(0, Math.min(tier, w.length - 1))]);
    }

    function mix(a: string, b: string, t: real, alpha: real): color {
        const pa = parseInt(a.slice(1), 16);
        const pb = parseInt(b.slice(1), 16);
        const lerp = (shift) => {
            const x = (pa >> shift) & 255;
            const y = (pb >> shift) & 255;
            return (x + (y - x) * t) / 255;
        };
        return Qt.rgba(lerp(16), lerp(8), lerp(0), alpha);
    }

    function roleColour(name: string): color {
        if (name === "accent")
            return root.colour.accent;
        if (name === "warning")
            return root.colour.warning;
        if (name === "text")
            return root.colour.text;
        if (name === "alarm" || name === "bright" || name === "mid" || name === "dim")
            return root.theme[name];
        return name;
    }

    readonly property color tint: theme.ramp[theme.ramp.length - 1]

    function lightCard(card: var): var {
        return root.light ? Scheme.lightCard(card) : card;
    }

    function legible(c: color): color {
        return root.light ? Scheme.lightAccent(String(c)) : c;
    }

    readonly property real readableAlpha: Scheme.readableAlpha([root.colour.surfaceSolid.r, root.colour.surfaceSolid.g, root.colour.surfaceSolid.b], [root.tint.r, root.tint.g, root.tint.b], root.labelAlphas.slice(0, 3), [0, root.config.material.fill[0], root.config.material.fill[1]], root.surfaceAlpha)

    function veil(alpha: real): color {
        return root.mix(root.tint, root.tint, 0, alpha);
    }

    function glassAt(i: real, alpha: real): color {
        return root.glassOf(root.rampAt(i, 1), alpha);
    }

    function glassOf(c: color, alpha: real): color {
        const grey = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        const keep = Math.max(0, Math.min(1, root.config.material.surfaceHue));
        return Qt.rgba(grey + (c.r - grey) * keep, grey + (c.g - grey) * keep, grey + (c.b - grey) * keep, alpha);
    }

    readonly property QtObject colour: QtObject {

        readonly property color surface: root.glassAt(root.config.colour.surface, root.surfaceAlpha)

        readonly property color surfaceSolid: root.glassAt(root.config.colour.surface, 1)

        readonly property color readableSurface: root.glassAt(root.config.colour.surface, root.readableAlpha)

        readonly property color rim: root.oled ? Qt.rgba(0, 0, 0, 0) : root.light ? root.veil(root.config.material.rim * 0.6) : Qt.rgba(1, 1, 1, root.config.material.rim)

        readonly property color chosen: root.colour.text

        property color onChosen

        onInkChanged: root.colour.onChosen = root.colour.ink
        Component.onCompleted: root.colour.onChosen = root.colour.ink

        readonly property color text: root.veil(root.labelAlphas[0])
        readonly property color textDim: root.veil(root.labelAlphas[1])
        readonly property color textFaint: root.veil(root.labelAlphas[2])

        readonly property color textGhost: root.veil(root.labelAlphas[3])

        readonly property color fill: root.veil(root.config.material.fill[0])
        readonly property color fillStrong: root.veil(root.config.material.fill[1])
        readonly property color fillStronger: root.veil(root.config.material.fill[2])

        readonly property color separator: root.veil(root.config.material.separator)

        readonly property color accent: root.theme[root.config.colour.accent]

        readonly property color accentFill: Qt.rgba(accent.r, accent.g, accent.b, root.config.material.accentFill)

        readonly property color accentBright: Qt.hsla(accent.hslHue, Math.max(accent.hslSaturation, 0.55), Math.min(Math.max(accent.hslLightness, 0.62), 0.82), 1)

        readonly property color accentGrey: {
            const l = accent.r * 0.2126 + accent.g * 0.7152 + accent.b * 0.0722;
            return Qt.rgba(l, l, l, 1);
        }

        readonly property color accentFillDull: {
            const k = Math.max(0, Math.min(1, root.config.material.accentDull));
            return Qt.rgba(
                accent.r + (accentGrey.r - accent.r) * k,
                accent.g + (accentGrey.g - accent.g) * k,
                accent.b + (accentGrey.b - accent.b) * k,
                root.config.material.accentFill
            );
        }

        readonly property real veilWeight: root.config.material.accentFill

        readonly property color alarm: root.theme.alarm

        readonly property color warning: root.theme.brass

        readonly property color warningFill: Qt.rgba(warning.r, warning.g, warning.b, root.config.material.accentFill)
        readonly property color alarmFill: Qt.rgba(alarm.r, alarm.g, alarm.b, root.config.material.accentFill)

        readonly property color error: root.theme.error ?? root.theme.alarm

        readonly property color failed: error

        readonly property color failedFill: Qt.rgba(failed.r, failed.g, failed.b, root.config.material.accentFill)

        readonly property color accentText: root.rampAt(1, 1)

        readonly property color ink: root.rampAt(0, 1)
        readonly property color paper: root.rampAt(root.theme.ramp.length - 1, 1)

        readonly property var spectrum: [root.theme.dim, root.theme.mid, root.theme.bright]

        readonly property var themePalette: {
            const t = root.theme;
            const r = t.ramp;
            return [r[1], t.alarm, t.bright, t.mid, t.dim, t.mid, t.bright, r[9], r[6], t.alarm, t.bright, t.mid, t.dim, t.mid, t.bright, r[10]].map(c => String(c));
        }

        readonly property var terminalPalette: root.config.files.terminal.palette === "theme" ? root.colour.themePalette : root.config.files.terminal.palette

        readonly property color updateAvailable: root.roleColour(root.config.updates.availableColour)
        readonly property color updateFailed: root.roleColour(root.config.updates.failedColour)
        readonly property color updateReady: root.roleColour(root.config.updates.readyColour)

        readonly property var overuse: ["#ef4444", "#c42828", "#961818", "#6e0f0f", "#4d0909", "#330505"]

        readonly property color changeNew: root.legible("#8fb8e8")
        readonly property color changeChanged: root.legible("#b9a3e3")
        readonly property color changeFixed: root.legible("#8fcfa6")
        readonly property color changeSettings: root.legible("#e3c58f")

        readonly property color weatherSun: root.legible("#f2d68f")
        readonly property color weatherMoon: root.legible("#eee6cc")
        readonly property color weatherRain: root.legible("#94bfea")
        readonly property color weatherSnow: root.legible("#d3e8f5")

        readonly property color speakerDiablo: root.legible("#a58bf5")
        readonly property color speakerMilim: root.legible("#f07fae")

        readonly property color providerClaude: "#d97757"
        readonly property color providerAntigravity: "#8c7bd1"
        readonly property color providerOpenRouter: "#5b8def"
        readonly property color providerFish: "#2f9e80"
        readonly property color providerFireworks: "#b06ad0"
        readonly property color providerGroq: "#b88a1e"
        readonly property color providerCartesia: "#d4588c"

        readonly property color debugPress: "#ff8a3d"
        readonly property color debugHover: "#3dd6ff"
        readonly property color debugDrag: "#ff4fd8"
        readonly property color debugWheel: "#9cff4f"
        readonly property color debugZone: "#ffe14f"

        readonly property color frame: root.config.edge.outerColour

        readonly property color scrim: Qt.rgba(0, 0, 0, 0.45)

        readonly property color seam: Qt.rgba(root.colour.paper.r, root.colour.paper.g, root.colour.paper.b, 0.08)

        readonly property color pane: root.blend(root.colour.surfaceSolid, root.colour.paper, 0.12)

        readonly property color island: root.colour.surfaceSolid

        readonly property color tile: root.veil(0.075)
    }

    readonly property bool hued: root.config.colour.hues === "panels" || root.config.colour.hues === "everywhere"

    readonly property bool huedAtRest: root.config.colour.hues === "everywhere"

    function huedOr(hue: color, plain: color): color {
        return root.hued ? hue : plain;
    }

    function hueFor(key: string, plain: color): color {
        const c = root.hue.of(key);
        return root.hued && c.a > 0 ? c : plain;
    }

    readonly property QtObject hue: QtObject {
        readonly property var ansi: root.theme.hues ?? Themes.slate.hues

        readonly property color sound: ansi.magenta
        readonly property color light: ansi.yellow
        readonly property color network: ansi.green
        readonly property color bluetooth: ansi.blue
        readonly property color tunnel: ansi.cyan
        readonly property color battery: ansi.green
        readonly property color processor: ansi.blue
        readonly property color graphics: ansi.green
        readonly property color memory: ansi.magenta
        readonly property color input: ansi.cyan
        readonly property color focus: ansi.blue

        function of(key: string): color {
            const k = String(key ?? "");
            if (k === "audio" || k === "sound" || k === "output" || k === "mic" || k === "mixer")
                return sound;
            if (k === "brightness" || k === "light" || k === "screens" || k === "display")
                return light;
            if (k === "network" || k === "wifi" || k === "wired" || k === "connections")
                return network;
            if (k === "bluetooth")
                return bluetooth;
            if (k === "vpn" || k === "tunnel")
                return tunnel;
            if (k === "battery" || k === "powermode" || k === "power")
                return battery;
            if (k === "keyboard" || k === "pointer" || k === "tablet" || k === "pen" || k === "input" || k === "shortcuts")
                return input;
            if (k === "focus" || k === "modes" || k === "clock" || k === "screentime")
                return focus;
            return "transparent";
        }
    }

    readonly property QtObject opacity: QtObject {
        readonly property real disabled: 0.4
        readonly property real trail: 0.55
        readonly property real glow: 0.8
        readonly property real menu: 0.92
    }

    readonly property QtObject stroke: QtObject {
        readonly property int line: 1
        readonly property int ring: root.font.stem
    }

    readonly property QtObject icon: QtObject {
        readonly property int small: Math.round(root.font.iconSize * 0.8)
        readonly property int normal: root.font.iconSize
        readonly property int large: Math.round(root.font.iconSize * 1.4)
        readonly property int huge: root.font.iconSize * 2
        readonly property int hero: root.font.iconSize * 3
    }

    readonly property QtObject font: QtObject {
        readonly property string family: root.config.font.family
        readonly property string icon: root.config.font.icon
        readonly property string brand: root.config.font.brand
        readonly property string lock: root.config.lock.font

        readonly property QtObject size: QtObject {
            readonly property int small: Math.round(root.tier(root.fontBase, root.config.font.scale, 0))
            readonly property int normal: Math.round(root.tier(root.fontBase, root.config.font.scale, 1))
            readonly property int large: Math.round(root.tier(root.fontBase, root.config.font.scale, 2))
            readonly property int display: Math.round(large * 1.5)
            readonly property int hero: Math.round(large * 5)
        }

        readonly property real leading: 4 / 3

        readonly property QtObject line: QtObject {
            readonly property int small: Math.round(root.font.size.small * root.font.leading)
            readonly property int normal: Math.round(root.font.size.normal * root.font.leading)
            readonly property int large: Math.round(root.font.size.large * root.font.leading)
        }

        readonly property int iconSize: Math.round(size.small * root.config.font.iconScale)

        readonly property int stem: Math.max(1, Math.round(size.small / root.fontBase))
    }

    readonly property QtObject press: QtObject {
        readonly property real plate: 0.96
        readonly property real ring: 0.94
        readonly property real ringHover: 1.12
        readonly property real glyph: 0.92
        readonly property real lift: 1.15
        readonly property real grab: 1.3
    }

    readonly property QtObject rounding: QtObject {

        readonly property real base: root.follows ? Compositor.rounding : root.config.rounding.base

        readonly property real small: at(0)
        readonly property real normal: at(1)
        readonly property real large: at(2)

        readonly property real power: root.follows ? Compositor.roundingPower : root.config.rounding.power

        function at(i: int): real {
            return root.tier(base, root.config.rounding.scale, i);
        }
    }

    readonly property QtObject padding: QtObject {
        readonly property int hair: Math.round(small / 2)
        readonly property int small: Math.round(root.tier(root.config.padding.base, root.config.padding.scale, 0))
        readonly property int normal: Math.round(root.tier(root.config.padding.base, root.config.padding.scale, 1))

        readonly property int card: Math.round(root.tier(root.config.padding.base, root.config.padding.scale, 2))
        readonly property int large: Math.round(root.tier(root.config.padding.base, root.config.padding.scale, 3))
        readonly property int huge: Math.round(root.tier(root.config.padding.base, root.config.padding.scale, 4))
    }

    readonly property QtObject button: QtObject {

        function at(list: var, i: int): real {
            return list[Math.max(0, Math.min(i, list.length - 1))];
        }

        function height(i: int): real {
            return at(root.config.button.heights, i);
        }

        function padX(i: int): real {
            return at(root.config.button.padX, i);
        }

        function iconSize(i: int): real {
            return at(root.config.button.iconSizes, i);
        }

        function iconGap(i: int): real {
            return at(root.config.button.iconGaps, i);
        }

        readonly property real seam: Math.max(3, Math.round(Appearance.rounding.small / 2))
        readonly property real seamRadius: Appearance.rounding.small
    }

    readonly property QtObject animation: QtObject {
        readonly property QtObject wait: QtObject {
            readonly property int fast: Math.round(root.tier(root.config.anim.base, root.config.anim.scale, 0))
            readonly property int normal: Math.round(root.tier(root.config.anim.base, root.config.anim.scale, 1))
            readonly property int slow: Math.round(root.tier(root.config.anim.base, root.config.anim.scale, 2))
        }

        readonly property QtObject fade: QtObject {
            readonly property int fast: root.still ? root.config.access.stillMs : root.animation.wait.fast
            readonly property int normal: root.still ? root.config.access.stillMs : root.animation.wait.normal
            readonly property int slow: root.still ? root.config.access.stillMs : root.animation.wait.slow
        }

        readonly property int fast: fade.fast
        readonly property int normal: fade.normal
        readonly property int slow: fade.slow

        readonly property real pace: Config.defaults.anim.base / Math.max(1, root.config.anim.base)

        readonly property real trackSpeed: root.config.anim.trackSpeed * pace
        readonly property real travelSpeed: (root.config.anim.travelSpeed ?? 22) * pace
        readonly property real revealSpeed: root.config.anim.revealSpeed * pace
        readonly property real railSpeed: root.config.anim.railSpeed * pace
        readonly property real resizeSpeed: root.config.anim.resizeSpeed * pace
        readonly property real scrollSpeed: root.config.anim.scrollSpeed
        readonly property real settleSpeed: revealSpeed * 0.5
        readonly property real snapSpeed: revealSpeed * 1.5

        readonly property real fadeEpsilon: 0.002

        readonly property int grace: root.config.anim.grace
        readonly property int dwell: root.config.anim.dwell
        readonly property int tooltip: root.config.anim.tooltip
        readonly property int longPress: root.config.anim.longPress ?? 480

        readonly property int settle: root.config.anim.settle
    }

    readonly property QtObject spring: QtObject {
        readonly property real stiffness: root.config.control.spring.stiffness
        readonly property real damping: root.config.control.spring.damping
        readonly property real mass: root.config.control.spring.mass
    }

    readonly property QtObject sizes: QtObject {

        readonly property int border: root.follows ? Compositor.gapsOut : root.config.edge.border
        readonly property int sidebarWidth: root.config.sidebar.width
        readonly property bool sidebarRail: true
        readonly property int glanceRailWidth: 46
        readonly property int railMarkWidth: Math.min(root.config.sidebar.railWidth, root.config.sidebar.width)
        readonly property int railWidth: root.config.sidebar.glance === "wide" ? Math.min(Math.max(railMarkWidth, glanceRailWidth), root.config.sidebar.width) : railMarkWidth
        readonly property int sidebarReserve: sidebarRail ? railWidth : sidebarWidth
        readonly property int streamHeight: root.config.stream.height
        readonly property real sidebarFlare: root.rounding.at(root.config.sidebar.flareTier)
        readonly property int workspaceSlot: root.config.sidebar.workspaces.slot
        readonly property int workspaceGap: root.config.sidebar.workspaces.gap

        readonly property int workspaceIcon: Math.round(root.font.iconSize * root.config.sidebar.workspaces.iconScale)
        readonly property int workspaceWindowPitch: Math.round(workspaceIcon * root.config.sidebar.workspaces.windowPitch)

        readonly property int workspaceMapBar: root.config.sidebar.workspaces.mapBar
        readonly property int workspaceMapGap: root.config.sidebar.workspaces.mapGap
        readonly property int workspaceBlock: root.config.sidebar.workspaces.block
        readonly property int workspaceBlockGap: root.config.sidebar.workspaces.blockGap
        readonly property real workspaceEmptyReach: root.config.sidebar.workspaces.emptyReach
        readonly property real workspaceBusyReach: root.config.sidebar.workspaces.busyReach
        readonly property real workspaceHover: root.config.sidebar.workspaces.hover
        readonly property int statusSlot: root.config.sidebar.status.slot
        readonly property int statusGap: root.config.sidebar.status.gap

        readonly property int traySlot: Math.min(root.config.sidebar.tray.slot, railMarkWidth)
        readonly property int trayGap: root.config.sidebar.tray.gap
        readonly property int trayIcon: Math.round(root.font.iconSize * root.config.sidebar.tray.iconScale)
        readonly property int trayRailIcon: Math.min(trayIcon, Math.round(traySlot * 0.72))

        readonly property real melt: root.config.blob.melt
        readonly property real meltFeather: root.config.blob.feather

        readonly property int minTarget: root.config.control.minTarget

        readonly property int windowGrab: root.config.windows.grab
        readonly property real windowScale: root.config.windows.scale
        readonly property real windowPlate: root.config.windows.plate
        readonly property int rowHeight: root.config.control.rowHeight
        readonly property int sliderHeight: root.config.control.sliderHeight
        readonly property int toggleWidth: root.config.control.toggleWidth
        readonly property int toggleHeight: root.config.control.toggleHeight

        readonly property int pickerOutline: root.config.picker.outline
        readonly property int launcherWidth: root.config.launcher.width
        readonly property int launcherIcon: root.config.launcher.iconSize

        readonly property int wallpaperReveal: root.lessMotion ? 0 : root.config.wallpaper.reveal

        readonly property int scrubStroke: root.config.media.stroke

        readonly property int mediaPanelWidth: root.config.media.panelWidth
        readonly property int notificationWidth: root.config.notifications.width
        readonly property int notificationBadge: root.config.notifications.badge
        readonly property int cornerZone: root.config.notifications.cornerZone

        readonly property int screenSliderWidth: root.config.screen.sliderWidth
        readonly property int screenValueWidth: root.config.screen.valueWidth

        readonly property int sessionButton: root.config.session.button
        readonly property int sessionIcon: Math.round(root.font.iconSize * root.config.session.iconScale)

        readonly property int settingsWidth: root.config.settings.width
        readonly property int settingsHeight: root.config.settings.height
        readonly property int settingsRail: root.config.settings.rail

        readonly property int settingsRailRow: root.config.settings.railRow
        readonly property int settingsPane: root.config.settings.pane

        readonly property int settingsGutter: root.config.settings.gutter

        readonly property int filesWidth: root.config.files.width
        readonly property int filesHeight: root.config.files.height

        readonly property real filesZoom: FilesZoom.clamp(root.config.files.zoom)
        readonly property int filesTile: Math.round(root.config.files.tile * filesZoom)
        readonly property int filesPreview: root.config.files.preview

        readonly property int filesSidebar: root.config.files.sidebar

        readonly property int filesRow: Math.round(root.font.line.small * filesZoom) + root.padding.small
        readonly property int filesThumbnail: root.config.files.thumbnail

        readonly property string filesTerminalFont: root.config.files.terminal.font

        readonly property int cornerIcon: Math.round(root.font.iconSize * root.config.corner.iconScale)

        readonly property int lockField: root.config.lock.fieldWidth
        readonly property real lockFieldHeight: root.font.line.small + root.padding.normal * 2
        readonly property real lockBlur: root.config.lock.blur
        readonly property real lockDim: root.config.lock.dim
        readonly property real lockDesaturate: root.config.lock.desaturate
        readonly property int lockDot: Math.round(root.font.iconSize * root.config.lock.dotScale)
        readonly property real lockClockShare: root.config.lock.clockShare
        readonly property bool lockClockStacked: root.config.lock.clockLayout === "stacked"

        readonly property real seam: 2
        readonly property real lockReveal: root.config.lock.revealSpeed

        readonly property int menuWidth: root.config.menu.width
        readonly property int menuMinHeight: root.config.menu.minHeight
        readonly property int menuMaxHeight: root.config.menu.maxHeight

        readonly property bool roundOuter: root.config.edge.roundOuter
        readonly property bool fullscreenEdge: root.config.edge.fullscreen

        readonly property real windowRadius: root.rounding.base + (root.follows ? Compositor.borderSize : 0) + root.config.edge.outerExtra
        readonly property real gap: border
        readonly property real band: border
    }
}
