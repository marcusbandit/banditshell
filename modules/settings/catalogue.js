.pragma library

const pct = v => `${Math.round(v * 100)}%`;
const placedText = (v, at) => {
    const want = Math.round(v * 100);
    const got = Math.round(at * 100);
    return at < 0 || got === want ? `${want}% from top` : `${want}% from top, moved ${got < want ? "up" : "down"} to fit`;
};
const signed = v => Math.abs(v) < 0.01 ? "as is" : (v > 0 ? "+" : "") + v.toFixed(2);
const kelvin = (s, v) => {
    const top = s.neutral || 6500;
    return v ? `${Math.round(top - v / 100 * (top - s.v("warmest")))} K` : "off";
};

const FILES_SORTS = [["name", "name"], ["mtime", "date"], ["size", "size"], ["kind", "type"]];
const PANEL_SHADES = ["black", "deep", "dark", "medium", "light", "pale", "palest"];
const LIGHT_PANEL_SHADES = ["white", "palest", "pale", "light", "soft", "medium", "grey"];

function shadeWord(light, v) {
    const words = light ? LIGHT_PANEL_SHADES : PANEL_SHADES;
    return words[Math.max(0, Math.min(words.length - 1, Math.round(v) || 0))];
}
const FILES_ORDERS = {
    name: ["A to Z", "Z to A"],
    mtime: ["newest", "oldest"],
    size: ["biggest", "smallest"],
    kind: ["A to Z", "Z to A"]
};

const MODES = [
    { id: "none", name: "none", icon: "radio_button_unchecked", detail: "everything as set", set: {} },
    { id: "work", name: "work", icon: "work", detail: "quiet · alarms through", set: { dnd: true, dndAlarms: true, notifPopups: 2 } },
    { id: "play", name: "play", icon: "sports_esports", detail: "quiet · fast power", set: { dnd: true, profile: "fast", notifPopups: 1 } },
    { id: "stream", name: "stream", icon: "cast", detail: "quiet · streamer mode", set: { dnd: true, stream: true, notifPopups: 1 } },
    { id: "sleep", name: "sleep", icon: "bedtime", detail: "quiet · warm and dim", set: { dnd: true, dndAlarms: true, warmth: 70, level: 40 } }
];

const LAYOUTS = [
    { id: "dwindle", name: "dwindle", detail: "each window splits the last" },
    { id: "master", name: "master", detail: "one big, the rest stack" },
    { id: "scrolling", name: "scrolling", detail: "columns on a strip · hyprscrolling" },
    { id: "hy3", name: "hy3", detail: "i3-style groups and tabs · hy3" },
    { id: "custom", name: "add custom", detail: "your own · drawn in the layout workshop" }
];

const CONTROL_NAMES = {
    network: "Wi-Fi", bluetooth: "Bluetooth", sound: "Sound", power: "Power mode", quiet: "Do not disturb", awake: "Keep awake",
    microphone: "Microphone", dark: "Dark mode", record: "Record", vpn: "VPN", volume: "Volume", brightness: "Brightness", nightlight: "Night light"
};

function controlNames(keys) {
    return String(keys).split(" ").filter(k => CONTROL_NAMES[k]).map(k => CONTROL_NAMES[k]).join(", ");
}

function screensRead(own) {
    return Object.keys(own || {}).map(name => `${name}=${own[name] ? "on" : "off"}`).join(" ");
}

function screensWritten(text) {
    const out = {};
    for (const part of String(text || "").split(/\s+/)) {
        const at = part.lastIndexOf("=");
        if (at > 0)
            out[part.slice(0, at)] = part.slice(at + 1) === "on";
    }
    return out;
}

const WIDGET_TITLES = {
    winLayouts: "Layout", via: "VIA layout", modes: "Modes", usage: "Today", recent: "Recent changes", nets: "Networks",
    devices: "Devices", volume: "Volume", apps: "Volume by app", walls: "Wallpapers", wallPlace: "Position", themes: "Theme", wsStyles: "Workspace style",
    chips: "Apps", folders: "Folders", overrides: "Icon overrides", startup: "Startup apps", rules: "App rules", clocks: "Other time zones",
    obs: "OBS", keys: "Keys", kbLayouts: "Layouts", battery: "Battery", update: "Updates", changes: "What’s new", about: "About",
    tunnels: "Tunnels", shortcuts: "Aliases and hotkeys", snippets: "Snippets", quicklinks: "Quicklinks", plugins: "Plugins", widgetPicker: "On the desktop"
};

const PAGES_SOURCE = {
    wifi: {
        id: "wifi", name: "Wi-Fi", icon: "wifi",
        groups: [
            { away: s => !s.networkMissing, rows: [
                { kind: "w", w: "networkManager" }
            ] },
            { away: s => !!s.networkMissing, rows: [
                { icon: "wifi", label: "Wi-Fi", k: "wifi", kind: "toggle", state: s => s.wifiBlocked || (s.v("wifi") ? s.wifiState : "off"), dis: s => s.wifiBlocked !== "" },
                { kind: "w", w: "nets", kw: "networks join password forget qr share scan portal sign in" },
                { icon: "autorenew", label: "Join Wi-Fi automatically", k: "autoJoin", kind: "toggle", state: s => s.v("autoJoin") ? "" : "waits to be told", dis: s => !!s.wifiBlocked || !s.v("wifi"), kw: "auto-join known networks" },
                { icon: "radar", label: "Refresh networks automatically", k: "keepFresh", kind: "toggle", cfg: "network.keepListFresh" }
            ] },
            { t: "Checks", away: s => !!s.networkMissing, rows: [
                { icon: "public", label: "Check for internet", k: "netCheck", kind: "toggle", cfg: "network.checkForInternet", state: s => s.v("netCheck") ? s.reach : "", kw: "internet check" },
                { icon: "login", label: "Sign-in page", k: "portalUri", kind: "text", cfg: "network.portalUri", placeholder: "Automatic", kw: "captive portal" }
            ] }
        ]
    },
    bluetooth: {
        id: "bluetooth", name: "Bluetooth", icon: "bluetooth",
        groups: [
            { rows: [
                { icon: "bluetooth", label: "Bluetooth", k: "bt", kind: "toggle", state: s => s.btMissing || (s.v("bt") ? `shows up as ${s.btName}` : "off"), dis: s => s.btMissing !== "" },
                { icon: "visibility", label: "Visible to others", k: "btVisible", kind: "toggle", dis: s => !s.v("bt"), kw: "discoverable visibility" },
                { icon: "handshake", label: "Allow pairing requests", k: "btPairable", kind: "toggle", dis: s => !s.v("bt"), kw: "pairable" }
            ] },
            { t: "Devices", rows: [
                { kind: "w", w: "devices", kw: "devices pair connect forget trusted blocked" }
            ] }
        ]
    },
    wired: {
        id: "wired", name: "Ethernet", icon: "lan",
        groups: [
            { away: s => !!s.networkMissing, rows: [
                { icon: "lan", label: "Ethernet", k: "wired", kind: "toggle", state: s => s.v("wired") || s.wiredMissing ? s.wiredDetail : "off", dis: s => s.wiredMissing, kw: "wired connection", layer: [
                        { icon: "autorenew", label: "Join Ethernet automatically", k: "wiredAuto", kind: "toggle", state: s => s.v("wiredAuto") ? "" : "waits to be told" }
                    ] }
            ] }
        ]
    },
    vpn: {
        id: "vpn", name: "Hotspot and VPN", icon: "vpn_lock",
        groups: [
            { t: "Hotspot", away: s => !!s.networkMissing, rows: [
                { icon: "wifi_tethering", label: "Share Ethernet over Wi-Fi", k: "hotspot", kind: "toggle", state: s => s.hotspotStatus, dis: s => s.hotspotBlocked },
                { icon: "badge", label: "Hotspot name", k: "hotspotName", kind: "text" },
                { icon: "key", label: "Hotspot password", k: "hotspotPass", kind: "secret", state: s => s.hotspotPasswordTrouble, bad: s => s.hotspotPasswordTrouble !== "" },
                { icon: "settings_input_antenna", label: "Hotspot band", k: "hotspotBand", kind: "seg", o: ["2.4 GHz", "5 GHz"] }
            ] },
            { t: "VPN", away: s => !!s.networkMissing, rows: [
                { kind: "w", w: "tunnels", kw: "vpn wireguard openvpn tunnel add import" }
            ] }
        ]
    },
    output: {
        id: "output", name: "Output", icon: "speaker",
        groups: [
            { rows: [
                { kind: "w", w: "volume", kw: "volume mute", fmt: pct },
                { icon: "speaker", label: "Play through", k: "output", kind: "choice", o: s => s.outputs, kw: "output device" },
                { icon: "unfold_more", label: "Volume key step", k: "volStep", kind: "seg", o: [[0.02, "2%"], [0.05, "5%"], [0.1, "10%"]], cfg: "volume.step", kw: "volume step" },
                { icon: "campaign", label: "Allow 150% volume", k: "overAmp", kind: "toggle", cfg: "volume.boost", kw: "volume above past 100 150 boost" }
            ] },
            { t: "Speakers and headphones", rows: [
                { icon: "speaker", label: "Speakers", k: "roleSpeakers", kind: "choice", cfg: "audio.speakers", o: s => [["", "Not set"]].concat(s.outputs), kw: "roles" },
                { icon: "headphones", label: "Headphones", k: "roleHeadphones", kind: "choice", cfg: "audio.headphones", o: s => [["", "Not set"]].concat(s.outputs), kw: "roles" }
            ] }
        ]
    },
    mic: {
        id: "mic", name: "Microphone", icon: "mic",
        groups: [
            { rows: [
                { icon: "mic", label: "Microphone", k: "input", kind: "choice", o: s => s.inputs, kw: "input device" },
                { icon: "graphic_eq", label: "Microphone level", k: "micLevel", kind: "slider", min: 0, max: 1, step: 0.01, fmt: pct }
            ] },
            { t: "Dictation", rows: [
                { icon: "keyboard_voice", label: "Dictation microphone", k: "dictMic", kind: "choice", o: s => s.dictationInputs, kw: "dictation microphone voice input device system default" },
                { icon: "translate", label: "Dictation language", k: "dictLang", kind: "choice", o: s => s.dictationLanguages, kw: "dictation language voice speech" },
                { icon: "auto_awesome", label: "Speak to ask", k: "dictateAsk", kind: "toggle", cfg: "launcher.dictateToAsk", dis: s => !s.v("aiOn"), kw: "dictation ask assistant launcher voice" },
                { icon: "input", label: "Send text to", k: "dictOutput", kind: "choice", o: s => s.dictationOutputs, kw: "dictation output type paste copy clipboard voice" }
            ] }
        ]
    },
    mixer: {
        id: "mixer", name: "Volume by app", icon: "tune",
        groups: [
            { rows: [
                { kind: "w", w: "apps", kw: "per-app volume mixer", fmt: pct }
            ] }
        ]
    },
    notifications: {
        id: "notifications", name: "Notifications", icon: "notifications",
        groups: [
            { rows: [
                { icon: "call_to_action", label: "Show in", k: "notifPlace", kind: "seg", o: [["corner", "screen corner"], ["island", "top island"]], cfg: "notifications.placement", kw: "notification position place island dynamic island top centre corner" },
                { icon: "timer", label: "Hide after", k: "notifTimeout", kind: "step", min: 1, max: 30, unit: " s", cfg: "notifications.timeout", extra: { icon: "send", tip: "send a test", act: "testNotif" }, kw: "notification timeout" },
                { icon: "stacks", label: "Shown at once", k: "notifPopups", kind: "step", min: 1, max: 8, cfg: "notifications.maxPopups", fmt: v => `${v}`, kw: "notification popups at once" },
                { icon: "inbox", label: "Keep in history", k: "notifHistory", kind: "step", min: 10, max: 500, step: 10, cfg: "notifications.maxHistory", fmt: v => `${v}`, kw: "notification history length" }
            ] },
            { t: "By app", rows: [
                { kind: "w", w: "rules", cfg: "notifications.rules", kw: "per-app notification rules" }
            ] },
            { t: "The island", rows: [
                { icon: "download_done", label: "Downloads", k: "islandDownloads", kind: "toggle", cfg: "island.downloads", state: s => s.v("islandDownloads") ? "says when a file lands" : "says nothing", kw: "island finished downloads announce" },
                { icon: "music_note", label: "Now playing", k: "islandMusic", kind: "toggle", cfg: "island.nowPlaying", state: s => s.v("islandMusic") ? "shows a new track unless its app is in front" : "only when you go up to it", kw: "island now playing track change music song" },
                { icon: "volume_up", label: "Volume and brightness", k: "islandLevels", kind: "toggle", cfg: "island.levels", kw: "island osd volume brightness level change pop up" },
                { icon: "screenshot_region", label: "Screenshots", k: "islandShots", kind: "toggle", cfg: "island.moments.screenshot", kw: "island screenshot taken copy edit" },
                { icon: "content_copy", label: "Copied text", k: "islandCopied", kind: "toggle", cfg: "island.moments.copied", kw: "island clipboard copied text picture" },
                { icon: "mic", label: "Mic and camera", k: "islandPrivacy", kind: "toggle", cfg: "island.moments.privacy", kw: "island privacy recording microphone camera screen in use" },
                { icon: "bluetooth", label: "Bluetooth", k: "islandBluetooth", kind: "toggle", cfg: "island.moments.bluetooth", kw: "island bluetooth device connected headphones battery" },
                { icon: "wifi", label: "Wi-Fi trouble", k: "islandWifi", kind: "toggle", cfg: "island.moments.wifi", kw: "island wifi network failed could not join" },
                { icon: "hourglass_bottom", label: "Show updates for", k: "islandGlance", kind: "step", min: 2, max: 30, unit: " s", cfg: "island.glanceSeconds", kw: "island notice glance time" },
                { icon: "width", label: "Island width", k: "islandWidth", kind: "slider", min: 360, max: 600, step: 10, fmt: v => `${Math.round(v)} px`, cfg: "island.width", kw: "island width size wide narrow" },
                { icon: "height", label: "Island list height", k: "islandList", kind: "slider", min: 40, max: 90, step: 5, fmt: v => `${Math.round(v)}%`, cfg: "island.listHeight", kw: "island notification list height tall screen" }
            ] }
        ]
    },
    alerts: {
        id: "alerts", name: "Alerts and media", icon: "music_note",
        groups: [
            { t: "Alerts", rows: [
                { icon: "notifications_active", label: "Alert sounds", k: "alerts", kind: "toggle", cfg: "sound.alerts", state: s => s.alertsDetail },
                { icon: "music_note", label: "Sound style", k: "alertSet", kind: "seg", o: ["soft", "clear", "wood"], cfg: "sound.alertSet", dis: s => !s.v("alerts") },
                { icon: "volume_down", label: "Alert volume", k: "alertVol", kind: "slider", min: 0, max: 1, step: 0.01, fmt: pct, cfg: "sound.alertVolume", dis: s => !s.v("alerts") }
            ] },
            { t: "Media", rows: [
                { icon: "swap_vert", label: "Scroll wheel skip", k: "wheelSeek", kind: "step", min: 0, max: 30, unit: " s", cfg: "media.wheelSeek", kw: "media controls scroll to seek" },
                { icon: "replay_5", label: "Short skip", k: "seekSmall", kind: "step", min: 1, max: 30, unit: " s", cfg: "media.seekSmall", kw: "skip lengths" },
                { icon: "forward_30", label: "Long skip", k: "seekLarge", kind: "step", min: 5, max: 120, step: 5, unit: " s", cfg: "media.seekLarge", kw: "skip lengths" }
            ] }
        ]
    },
    screens: {
        id: "screens", name: "Screens", icon: "desktop_windows",
        groups: [
            { t: s => `${s.selMon} · ${s.selMonWhat}`, rows: [
                { icon: "drag_pan", label: "Arrangement", k: "scr:layout", kind: "fact", text: "", kw: "screen arrangement position monitors layout drag snap centre nudge apply" },
                { icon: "power_settings_new", label: "Use this screen", k: "scr:on", kind: "toggle", state: s => s.onlyOn ? "the last one stays on" : "", pending: s => s.pendingNote("on"), dis: s => s.onlyOn, kw: "turn a screen off" },
                { icon: "flip", label: "Mirror screen", k: "scr:mirror", kind: "choice", o: s => [["", "Nothing"]].concat(s.mirrorChoices.map(m => [m, m])), pending: s => s.pendingNote("mirror"), dis: s => !s.v("scr:on"), kw: "clone duplicate screen" },
                { icon: "aspect_ratio", label: "Resolution", k: "scr:res", kind: "choice", o: s => s.resolutions, pending: s => s.pendingNote("res"), dis: s => !s.v("scr:on") },
                { icon: "speed", label: "Refresh rate", k: "scr:hz", kind: "choice", o: s => s.rates, pending: s => s.pendingNote("hz"), dis: s => !s.v("scr:on") },
                { icon: "zoom_in", label: "Scale", k: "scr:scale", kind: "seg", o: [[0.75, "75%"], [1, "100%"], [1.25, "125%"], [1.5, "150%"], [1.75, "175%"], [2, "200%"]], pending: s => s.pendingNote("scale"), dis: s => !s.v("scr:on") },
                { icon: "screen_rotation", label: "Rotation", k: "scr:rot", kind: "seg", o: [[0, "0°"], [90, "90°"], [180, "180°"], [270, "270°"]], pending: s => s.pendingNote("rot"), dis: s => !s.v("scr:on"), kw: "rotation portrait" },
                { icon: "motion_photos_auto", label: "Variable refresh rate", k: "scr:vrr", kind: "toggle", pending: s => s.pendingNote("vrr"), dis: s => !s.v("scr:on"), kw: "vrr freesync" },
                { icon: "grid_view", label: "Workspaces here", k: "scr:ws", kind: "choice", o: s => s.bandChoices, dis: s => !s.v("scr:on"), kw: "workspaces per screen" },
                { icon: "side_navigation", label: "Sidebar here", k: "scr:bar", kind: "toggle", cfg: "sidebar.perScreen", dis: s => !s.v("scr:on") || !s.v("sidebar"), kw: "sidebar per screen" }
            ] }
        ]
    },
    light: {
        id: "light", name: "Light and warmth", icon: "brightness_6",
        groups: [
            { rows: [
                { icon: "brightness_6", label: "Brightness", k: "level", kind: "slider", min: 5, max: 100, fmt: v => `${Math.round(v)}%`, cfg: "screen.level", state: s => s.brightnessMissing, dis: s => s.brightnessMissing !== "", kw: "brightness" },
                { icon: "nightlight", label: "Night light warmth", k: "warmth", kind: "slider", min: 0, max: 100, fmtS: kelvin, cfg: "screen.warmth", kw: "night light warmth" },
                { icon: "thermostat", label: "Max warmth", k: "warmest", kind: "step", min: 1500, max: 4000, step: 100, unit: " K", cfg: "screen.warmest", kw: "night light" },
                { icon: "gradient", label: "Fade over", k: "warmEase", kind: "step", min: 0, max: 120, step: 5, unit: " min", cfg: "screen.easeMinutes", dis: s => s.v("nightSched") === "off", kw: "night light ease gradual slowly" },
                { icon: "schedule", label: "Night light schedule", k: "nightSched", kind: "seg", o: ["off", "sunset", "set times"], cfg: "screen.schedule", state: s => s.scheduleDetail, kw: "night light schedule" },
                { icon: "bedtime", label: "Warm from", k: "warmFrom", kind: "slider", min: 0, max: 1425, step: 15, fmtS: (s, v) => s.minuteText(v), cfg: "screen.warmFrom", dis: s => s.v("nightSched") !== "set times", kw: "night light schedule start" },
                { icon: "wb_twilight", label: "Warm until", k: "warmTo", kind: "slider", min: 0, max: 1425, step: 15, fmtS: (s, v) => s.minuteText(v), cfg: "screen.warmTo", dis: s => s.v("nightSched") !== "set times", kw: "night light schedule end" }
            ] }
        ]
    },
    colour: {
        id: "colour", name: "Colour", icon: "palette",
        groups: [
            { rows: [
                { icon: "dark_mode", label: "Light or dark", k: "scheme", kind: "seg", o: ["light", "dark", "auto"], cfg: "colour.mode", state: s => s.schemeDetail, extra: { icon: "schedule", tip: "set night light’s schedule", act: "nightSchedule" }, kw: "dark mode dark apps light mode night theme colour scheme apps appearance auto" },
                { icon: "contrast", label: "OLED black", k: "oled", kind: "toggle", cfg: "colour.oled", dis: s => s.lightShell, state: s => s.lightShell ? "only when dark" : "", kw: "oled amoled pure black true black dark panels screen pixels off" },
                { kind: "w", w: "themes", kw: "theme palette" },
                { kind: "w", w: "themeEditor", kw: "theme editor studio custom colours create own theme save" },
                { icon: "light_mode", label: "Light theme", k: "lightTheme", kind: "choice", o: s => s.themeChoices, cfg: "colour.lightTheme", kw: "theme light mode day set as light theme" },
                { icon: "bedtime", label: "Dark theme", k: "darkTheme", kind: "choice", o: s => s.themeChoices, cfg: "colour.darkTheme", kw: "theme dark mode night set as dark theme" },
                { icon: "colorize", label: "Match wallpaper colour", k: "fromWall", kind: "toggle", cfg: "themeFromWallpaper", state: s => s.v("fromWall") ? s.wallName : "", kw: "theme from wallpaper" },
                { icon: "format_color_fill", label: "Highlight strength", k: "accent", kind: "seg", o: [["dim", "soft"], ["mid", "normal"], ["bright", "strong"]], swatches: true, cfg: "colour.accent", kw: "accent strength dim mid bright" },
                { icon: "colors", label: "Colour coding", k: "hues", kind: "seg", o: [["off", "off"], ["panels", "panels"], ["everywhere", "everywhere"]], cfg: "colour.hues", kw: "colour coding hues colourful icons system colours network bluetooth sound brightness memory processor flat grey" },
                { icon: "layers", label: "Panel shade", k: "surface", kind: "slider", min: 0, max: 6, step: 1, fmtS: (s, v) => shadeWord(s?.lightShell, v), dis: s => s.v("oled") && !s.lightShell, state: s => s.v("oled") && !s.lightShell ? "black while OLED black is on" : "", cfg: "colour.surface", kw: "surface depth ramp background darker lighter" },
                { icon: "opacity", label: "Panel transparency", k: "surfaceAlpha", kind: "slider", min: 0, max: 0.5, step: 0.01, fmt: pct, dis: s => s.v("oled") && !s.lightShell, state: s => s.v("oled") && !s.lightShell ? "black while OLED black is on" : "", cfg: "material.surfaceAlpha", kw: "transparency" }
            ] }
        ]
    },
    wallpaper: {
        id: "wallpaper", name: "Wallpaper", icon: "wallpaper",
        groups: [
            { rows: [
                { icon: "wallpaper", label: "Show wallpaper", k: "wallOn", kind: "toggle", cfg: "wallpaper.enabled", kw: "wallpaper off black background none" },
                { icon: "select_window", label: "Apply to", k: "wallTarget", kind: "seg", o: ["this screen", ["everywhere", "all screens"]], cfg: "wallpaper.perScreen", away: s => s.screenCount < 2, kw: "one screen everywhere" },
                { kind: "w", w: "walls", kw: "pick wallpaper" },
                { kind: "w", w: "wallPlace", away: s => !s.v("wallOn") || !s.cropped, kw: "wallpaper position crop focus part shown move" },
                { icon: "folder", label: "Folder", k: "wallDir", kind: "path", cfg: "wallpaper.dir", kw: "wallpaper folder" }
            ] },
            { t: "Motion", rows: [
                { icon: "animation", label: "Play animated wallpapers", k: "wallAnim", kind: "toggle", cfg: "wallpaper.animate", kw: "animated wallpapers" },
                { icon: "volume_up", label: "Play their sound", k: "wallAudio", kind: "toggle", cfg: "wallpaper.audio", dis: s => !s.v("wallAnim"), kw: "wallpaper audio" },
                { icon: "grain", label: "Transition", k: "wallTransition", kind: "seg", o: [["pixels", "pixels"], ["reveal", "reveal"]], cfg: "wallpaper.transition", kw: "wallpaper transition contagion pixels reveal" },
                { icon: "person", label: "Character outlines", kind: "button", btn: s => s.cutoutButton, act: "installCutout", state: s => s.cutoutNote, away: s => s.v("wallTransition") !== "pixels", dis: s => s.cutoutBusy, kw: "wallpaper transition outline character cut out" },
                { icon: "blur_circular", label: "Transition time", k: "wallReveal", kind: "slider", min: 0, max: 2000, step: 50, fmt: v => v ? `${v} ms` : "instant", cfg: "wallpaper.reveal", extra: { icon: "play_arrow", tip: "play it", act: "previewReveal" }, kw: "reveal animation" },
                { icon: "crop", label: "Crop allowance", k: "wallFit", kind: "slider", min: 1, max: 2, step: 0.05, fmt: v => `${v.toFixed(2)}×`, cfg: "wallpaper.fit", kw: "wallpaper fit" }
            ] }
        ]
    },
    type: {
        id: "type", name: "Text and icons", icon: "text_fields",
        groups: [
            { rows: [
                { icon: "text_fields", label: "Font", k: "font", kind: "choice", o: s => s.fonts, cfg: "font.family" },
                { icon: "interests", label: "Icon style", k: "iconFont", kind: "seg", o: [["Material Symbols Rounded", "rounded"], ["Material Symbols Outlined", "outlined"], ["Material Symbols Sharp", "sharp"]], cfg: "font.icon", kw: "icon fonts" },
                { icon: "format_size", label: "Text size", k: "fontBase", kind: "seg", o: [[8, "16"], [9, "18"], [10, "20"]], cfg: "font.base", dis: s => s.v("largerText"), state: s => s.v("largerText") ? "set by larger text" : "" },
                { icon: "photo_size_select_small", label: "Icon size", k: "iconScale", kind: "slider", min: 0.8, max: 1.6, step: 0.05, fmt: v => `${v.toFixed(2)}×`, cfg: "font.iconScale" }
            ] }
        ]
    },
    shape: {
        id: "shape", name: "Shape and motion", icon: "rounded_corner",
        groups: [
            { rows: [
                { icon: "sync_alt", label: "Follow Hyprland", k: "follow", kind: "toggle", cfg: "compositor.follow", state: s => s.v("follow") ? s.followDetail : "uses the values below", dis: s => s.v("bare"), kw: "compositor corners gaps" },
                { icon: "rounded_corner", label: "Corner rounding", k: "rounding", kind: "slider", min: 0, max: 30, fmt: v => `${v} px`, cfg: "rounding.base", dis: s => s.v("bare"), kw: "corner rounding" },
                { icon: "crop_square", label: "Corner squareness", k: "power", kind: "slider", min: 2, max: 10, step: 0.5, fmt: v => v <= 2 ? "circle" : `power ${v}`, cfg: "rounding.power", dis: s => s.v("bare"), kw: "corner rounding squircle" },
                { icon: "border_outer", label: "Frame width", k: "border", kind: "slider", min: 0, max: 24, fmt: v => `${v} px`, cfg: "edge.border", dis: s => s.v("bare"), kw: "gaps window border band" },
                { icon: "rounded_corner", label: "Rounded screen corners", k: "roundOuter", kind: "toggle", cfg: "edge.roundOuter", kw: "outer screen corners" },
                { icon: "fit_screen", label: "Edge over fullscreen", k: "fullscreenEdge", kind: "toggle", cfg: "edge.fullscreen", state: s => s.v("fullscreenEdge") ? "glass ring" : "plain fullscreen", dis: s => s.v("bare"), kw: "fullscreen border ring film letterbox" },
                { icon: "border_color", label: "Accent window borders", k: "pushBorders", kind: "toggle", cfg: "compositor.pushBorders", away: s => !s.hyprland, kw: "push theme window borders colour" },
                { icon: "border_style", label: "Border thickness", k: "borderSize", kind: "slider", min: 0, max: 8, fmt: v => v ? `${v} px` : "none", away: s => !s.hyprland, kw: "window border size width hyprland border_size" },
                { icon: "space_bar", label: "Space between windows", k: "gapsIn", kind: "slider", min: 0, max: 20, fmt: v => v ? `${v * 2} px` : "none", away: s => !s.hyprland, kw: "window gaps inner gap spacing hyprland gaps_in" },
                { icon: "crop_free", label: "Hide outer frame", k: "bare", kind: "toggle", cfg: "edge.bare", kw: "bare mode" }
            ] },
            { t: "Motion", rows: [
                { icon: "motion_blur", label: "Animation time", k: "anim", kind: "slider", min: 80, max: 500, step: 10, fmt: v => `${v} ms`, cfg: "anim.base", dis: s => s.v("reduceMotion"), kw: "animation speed" },
                { icon: "swipe_vertical", label: "Workspace slide", k: "workspaceSlide", kind: "slider", min: 0, max: 250, step: 10, fmt: v => v > 0 ? `${v} ms` : "off", cfg: "anim.workspaceSlide", dis: s => s.v("reduceMotion"), kw: "workspace switch animation hyprland slide" }
            ] }
        ]
    },
    sidebar: {
        id: "sidebar", name: "Sidebar", icon: "side_navigation",
        groups: [
            { rows: [
                { icon: "side_navigation", label: "Show it", k: "sidebar", kind: "toggle", cfg: "sidebar.enabled", keys: "shell:screen.sidebar.toggle" },
                { icon: "width", label: "Width", k: "railWidth", kind: "slider", min: 18, max: 44, fmt: v => `${Math.round(v)} px`, cfg: "sidebar.railWidth", state: s => s.v("sidebar") ? "" : "the sidebar is off", dis: s => !s.v("sidebar"), kw: "sidebar bar size bigger smaller wide thin narrow" },
                { icon: "desktop_windows", label: "Screens with a sidebar", k: "barScreens", kind: "board", cfg: "sidebar.perScreen", away: s => s.screenNames.length < 2, state: s => s.v("sidebar") ? "" : "the sidebar is off", dis: s => !s.v("sidebar"), fmt: v => v ? v.replace(/=/g, " ") : "all", kw: "sidebar bar monitor screen hide off per screen" },
                { icon: "schedule", label: "Clock and battery", k: "sbGlance", kind: "choice", o: [["rail", "bottom of sidebar"], ["rail top", "top of sidebar"], ["top", "floating top bar"], ["tabs", "tabs beside sidebar"], ["wide", "wider sidebar"], ["off", "off"]], cfg: "sidebar.glance", state: s => s.v("sidebar") ? "" : "the sidebar is off", dis: s => !s.v("sidebar"), kw: "clock time battery glance rest resting place where rail bottom top pill tabs wide wider" },
            ] },
            { t: "Workspaces", rows: [
                { icon: "palette", label: "App icons", k: "iconMode", kind: "seg", o: ["colour", ["mono", "single colour"]], cfg: "sidebar.workspaces.iconMode", kw: "tray notification app icons colour single mono" },
                { icon: "filter_5", label: "Workspaces always shown", k: "persistent", kind: "step", min: 1, max: 10, cfg: "sidebar.workspaces.persistent", fmt: v => `${v}`, kw: "always-shown workspaces" },
                { icon: "stacks", label: "Special workspaces", k: "specialsShown", kind: "toggle", cfg: "sidebar.workspaces.rack", state: s => s.specialNames.join(" · ") || "none yet", kw: "scratchpad special", layer: [
                    { kind: "w", w: "specials" }
                ] }
            ] },
            { t: "Clock and date", rows: [
                { icon: "schedule", label: "Clock", k: "sbClock", kind: "seg", o: ["stacked", "one line", "off"], cfg: "sidebar.clock.style", state: s => s.v("sbGlance") === "off" ? "the clock is hidden" : "", dis: s => s.v("sbGlance") === "off", kw: "sidebar clock style rail rest compact stacked one line hide" },
                { icon: "format_size", label: "Clock size", k: "sbClockSize", kind: "seg", o: ["small", "large"], cfg: "sidebar.clock.size", state: s => s.v("sbGlance") === "off" || s.v("sbClock") === "off" ? "the clock is hidden" : ["rail", "rail top"].includes(s.v("sbGlance")) ? "" : "only in the sidebar", dis: s => !["rail", "rail top"].includes(s.v("sbGlance")) || s.v("sbClock") === "off", kw: "sidebar clock size big small large rail rest compact" },
                { icon: "calendar_today", label: "Date", k: "sbDate", kind: "seg", o: [["day and month", "14 Oct"], ["day", "14"], ["off", "off"]], cfg: "sidebar.clock.date", state: s => s.v("sbGlance") === "off" || s.v("sbClock") === "off" ? "the clock is hidden" : ["rail", "rail top"].includes(s.v("sbGlance")) ? "" : "only in the sidebar", dis: s => !["rail", "rail top"].includes(s.v("sbGlance")) || s.v("sbClock") === "off", kw: "sidebar calendar date hide" }
            ] },
            { t: "Tray", rows: [
                { icon: "apps", label: "Tray", k: "tray", kind: "toggle", cfg: "sidebar.tray.enabled", state: s => `${s.trayCount} apps`, kw: "tray sidebar icons apps running" },
                { icon: "more_horiz", label: "Most icons", k: "trayMax", kind: "step", min: 1, max: 12, cfg: "sidebar.tray.max", fmt: v => `${v}`, state: s => s.v("tray") ? "" : "the tray is off", dis: s => !s.v("tray"), kw: "tray icons count" }
            ] },
            { t: "Status", rows: [
                { icon: "sync", label: "Update button", k: "sbUpdate", kind: "seg", o: [["always", "always"], ["new", "when available"], ["never", "never"]], cfg: "sidebar.update", kw: "sidebar update button hide" },
                { icon: "mic", label: "Microphone in use", k: "sbSound", kind: "toggle", cfg: "sidebar.status.sound", kw: "sidebar status icons sound mic listening" },
                { icon: "battery_5_bar", label: "Battery", k: "sbBatt", kind: "toggle", cfg: "sidebar.status.battery", state: s => s.hasBattery ? "" : "no battery in this machine", dis: s => !s.hasBattery, kw: "sidebar status icons" }
            ] }
        ]
    },
    windows: {
        id: "windows", name: "Windows", icon: "select_window",
        groups: [
            { t: "Layout", rows: [
                { kind: "w", w: "winLayouts", kw: "tiling layout dwindle master scrolling hy3 custom workshop draw lua" }
            ] },
            { t: "Moving", rows: [
                { icon: "vertical_align_top", label: "Bottom edge lifts windows", k: "edgeLift", kind: "toggle", cfg: "windows.edge" },
                { icon: "swap_horiz", label: "Dropping on a window", k: "dropMode", kind: "seg", o: ["move", "swap"], cfg: "windows.mode", kw: "move swap" },
                { icon: "trending_flat", label: "Follow moved windows", k: "followSent", kind: "toggle", cfg: "windows.follow", state: s => s.v("followSent") ? "you go with it" : "you stay put" }
            ] },
            { t: "Panel widths", rows: [
                { icon: "search", label: "Width", k: "launcherW", kind: "slider", min: 600, max: 1200, step: 20, fmt: v => `${v} px`, cfg: "launcher.width", away: s => s.v("concept") !== "list", kw: "panel sizes" },
                { icon: "menu", label: "Menu width", k: "menuW", kind: "slider", min: 320, max: 560, step: 10, fmt: v => `${v} px`, cfg: "menu.width", kw: "panel sizes" }
            ] }
        ]
    },
    launcher: {
        id: "launcher", name: "Launcher", icon: "search",
        groups: [
            { t: "Layout", rows: [
                { icon: "view_agenda", label: "Style", k: "concept", kind: "seg", o: ["list", "alphabet"], cfg: "launcher.concept", kw: "launcher layout" },
                { icon: "vertical_align_center", label: "Search position", k: "searchAt", kind: "slider", min: 0, max: 1, step: 0.01, ends: ["top", "bottom"], fmtS: (s, v) => placedText(v, s.launcherPlaced ?? -1), cfg: "launcher.list.searchAt", away: s => s.v("concept") !== "list", kw: "launcher position height vertical move up down raise lower top centre center search bar" },
                { icon: "desktop_windows", label: "Open on", k: "launcherScreen", kind: "choice", o: s => [["", "The focused screen"]].concat(s.monitorNames.map(m => [m, m])), cfg: "launcher.screen", kw: "launcher screen monitor display open on primary multi monitor pin" },
                { icon: "keyboard_return", label: "Escape key", k: "launcherEscape", kind: "seg", o: [["back", "step back"], ["close", "close"]], cfg: "launcher.escape", kw: "escape esc key close step back launcher" },
                { icon: "push_pin", label: "Show pinned", k: "listPinned", kind: "toggle", cfg: "launcher.list.pinned", dis: s => s.v("concept") !== "list", kw: "pinned favourites quick launch grid icons" },
                { icon: "schedule", label: "Show recent items", k: "listRecents", kind: "toggle", cfg: "launcher.list.recents", dis: s => s.v("concept") !== "list", kw: "recent apps launcher icons" },
                { icon: "animation", label: "Animate preview", k: "animatePreview", kind: "toggle", cfg: "launcher.animatePreview", dis: s => s.v("concept") !== "list", kw: "preview peek card animate resize frame motion" },
                { icon: "photo_size_select_large", label: "Icon size", k: "launcherIcon", kind: "slider", min: 18, max: 48, step: 2, fmt: v => `${v} px`, cfg: "launcher.iconSize", away: s => s.v("concept") !== "list", kw: "launcher icon size" },
                { icon: "photo_size_select_large", label: "Icon size", k: "alphabetIcon", kind: "slider", min: 24, max: 64, step: 2, fmt: v => `${v} px`, cfg: "launcher.alphabet.icon", away: s => s.v("concept") === "list", kw: "launcher alphabet icon size" },
                { icon: "search", label: "Width", k: "alphabetW", kind: "slider", min: 520, max: 1100, step: 20, fmt: v => `${v} px`, cfg: "launcher.alphabet.width", away: s => s.v("concept") === "list", kw: "launcher alphabet panel sizes" },
                { icon: "star", label: "Favourites at the top", k: "alphabetFavourites", kind: "step", min: 0, max: 14, cfg: "launcher.alphabet.favourites", fmt: v => v ? `${v}` : "none", away: s => s.v("concept") === "list", kw: "launcher alphabet favourites starred pinned count" },
                { icon: "trending_up", label: "Habit fades over", k: "halfLife", kind: "step", min: 1, max: 60, unit: " days", cfg: "launcher.halfLifeDays", extra: { icon: "history", tip: "forget what it learned", act: "forgetHabit" }, kw: "app ranking by habit" }
            ] },
            { t: "Search results", rows: [
                { icon: "visibility", label: "Hidden files", k: "hiddenFiles", kind: "seg", o: ["off", ".config", "all"], cfg: "launcher.hiddenFiles", kw: "hidden files dotfiles .config search results" },
                { icon: "filter_alt_off", label: "Skip ignored files", k: "ignoredFiles", kind: "toggle", cfg: "launcher.ignoredFiles", kw: "gitignore ignore ignored files build node_modules search names" },
                { icon: "currency_exchange", label: "Currency", k: "currency", kind: "choice", o: s => s.currencies, cfg: "launcher.currency", state: s => s.ratesNote, kw: "currency money exchange rates convert" },
                { icon: "find_in_page", label: "Search inside files", k: "contents", kind: "toggle", cfg: "launcher.contents", kw: "search inside files contents text ripgrep grep" },
                { icon: "travel_explore", label: "Search engine", k: "webSearch", kind: "choice", o: [["https://duckduckgo.com/?q=%s", "DuckDuckGo"], ["https://www.google.com/search?q=%s", "Google"], ["https://www.bing.com/search?q=%s", "Bing"], ["https://search.brave.com/search?q=%s", "Brave"], ["https://www.startpage.com/do/search?q=%s", "Startpage"], ["https://www.ecosia.org/search?q=%s", "Ecosia"], ["https://kagi.com/search?q=%s", "Kagi"]], cfg: "launcher.webSearch", kw: "web search engine google duckduckgo bing" }
            ] },
            { t: "From the shell", rows: [
                { icon: "history", label: "Recent documents", k: "shellRecent", kind: "toggle", cfg: "launcher.shell.recent", kw: "recent documents files opened results" },
                { icon: "keyboard", label: "Keybinds", k: "shellKeys", kind: "toggle", cfg: "launcher.shell.keys", kw: "keybinds shortcuts hotkeys results" },
                { icon: "bolt", label: "Shell actions", k: "shellActions", kind: "toggle", cfg: "launcher.shell.actions", kw: "actions commands results shell" },
                { icon: "inventory_2", label: "Tray apps", k: "shellTray", kind: "toggle", cfg: "launcher.shell.tray", kw: "tray apps background results" },
                { icon: "layers", label: "Special workspaces", k: "shellWorkspaces", kind: "toggle", cfg: "launcher.shell.workspaces", kw: "special workspaces scratchpad results" }
            ] },
            { t: "When nothing fits", rows: [
                { icon: "travel_explore", label: "Web search", k: "fallbackWeb", kind: "toggle", cfg: "launcher.fallbacks.web", kw: "fallback web search" },
                { icon: "smart_display", label: "YouTube", k: "fallbackYoutube", kind: "toggle", cfg: "launcher.fallbacks.youtube", kw: "fallback youtube video search" },
                { icon: "menu_book", label: "Wikipedia", k: "fallbackWikipedia", kind: "toggle", cfg: "launcher.fallbacks.wikipedia", kw: "fallback wikipedia" },
                { icon: "map", label: "Map", k: "fallbackMaps", kind: "toggle", cfg: "launcher.fallbacks.maps", kw: "fallback map places openstreetmap" },
                { icon: "terminal", label: "Run in a terminal", k: "fallbackTerminal", kind: "toggle", cfg: "launcher.fallbacks.terminal", kw: "fallback run command terminal shell" }
            ] },
            { t: "Typing", rows: [
                { icon: "front_hand", label: "Emoji skin tone", k: "skinTone", kind: "choice", o: [["none", "✋ default"], ["light", "✋🏻 light"], ["medium-light", "✋🏼 medium light"], ["medium", "✋🏽 medium"], ["medium-dark", "✋🏾 medium dark"], ["dark", "✋🏿 dark"]], cfg: "launcher.typing.skinTone", kw: "emoji skin tone hands people colour" },
                { icon: "content_paste_search", label: "Clipboard in search", k: "clipboardInSearch", kind: "toggle", cfg: "launcher.typing.clipboard", kw: "clipboard history search results paste" },
                { icon: "notifications", label: "Notifications in search", k: "notificationsInSearch", kind: "toggle", cfg: "launcher.typing.notifications", kw: "notification history search results messages private" }
            ] },
            { t: "Snippets", rows: [
                { kind: "w", w: "snippets", kw: "snippets saved text expand keyword placeholders" }
            ] },
            { t: "Quicklinks", rows: [
                { kind: "w", w: "quicklinks", kw: "quicklinks search shortcuts keywords urls youtube github wiki" }
            ] },
            { t: "Power tools", rows: [
                { icon: "terminal", label: "Script folders", k: "scriptsFolder", kind: "text", mono: true, cfg: "launcher.powerTools.scriptsFolder", placeholder: "~/.config/banditshell/scripts, ~/scripts", kw: "script commands raycast scripts folder folders directory" },
                { icon: "folder_code", label: "Project folders", k: "projectFolders", kind: "text", mono: true, cfg: "launcher.powerTools.projectFolders", placeholder: "~/Projects, ~/Work", kw: "projects git repositories code folders" },
                { icon: "account_tree", label: "Project folder depth", k: "projectDepth", kind: "step", min: 1, max: 4, cfg: "launcher.powerTools.projectDepth", fmt: v => v === 1 ? "1 level" : `${v} levels`, kw: "projects search depth" },
                { icon: "folder_off", label: "Leave out folders", k: "projectSkip", kind: "text", mono: true, cfg: "launcher.powerTools.projectSkip", placeholder: "_archive, old", kw: "projects folders hide skip exclude archive" },
                { icon: "description", label: "Note folders", k: "noteFolders", kind: "text", mono: true, cfg: "launcher.powerTools.noteFolders", placeholder: "~/Obsidian, ~/Notes", kw: "notes obsidian vaults folders" },
                { icon: "visibility_off", label: "Leave out vaults", k: "noteSkip", kind: "text", mono: true, cfg: "launcher.powerTools.noteSkip", placeholder: "Archive, ~/Obsidian/Work", kw: "notes obsidian vaults hide skip private exclude" },
                { icon: "note_add", label: "New notes go to", k: "noteVault", kind: "choice", o: s => s.noteVaults, cfg: "launcher.powerTools.noteVault", kw: "notes obsidian vault new note default" },
                { icon: "edit_note", label: "Quick notes folder", k: "quickNoteFolder", kind: "text", mono: true, cfg: "launcher.powerTools.quickNoteFolder", placeholder: "~/Notes", kw: "quick notes capture jot folder markdown" },
                { icon: "timer", label: "Focus round", k: "focusMinutes", kind: "step", min: 5, max: 120, step: 5, unit: " min", cfg: "launcher.powerTools.focusMinutes", kw: "pomodoro focus work minutes" },
                { icon: "coffee", label: "Short break", k: "breakMinutes", kind: "step", min: 1, max: 30, unit: " min", cfg: "launcher.powerTools.breakMinutes", kw: "pomodoro short break minutes" },
                { icon: "self_improvement", label: "Long break", k: "longBreakMinutes", kind: "step", min: 5, max: 60, step: 5, unit: " min", cfg: "launcher.powerTools.longBreakMinutes", kw: "pomodoro long break minutes" },
                { icon: "coffee", label: "Rounds before long break", k: "roundsBeforeLongBreak", kind: "step", min: 2, max: 8, cfg: "launcher.powerTools.roundsBeforeLongBreak", fmt: v => `${v}`, kw: "pomodoro rounds long break" }
            ] },
            { t: "Developer tools", rows: [
                { icon: "dns", label: "SSH hosts", k: "devOpsSsh", kind: "toggle", cfg: "launcher.devOps.ssh", kw: "ssh hosts servers remote connect terminal known_hosts" },
                { icon: "lan", label: "Listening ports", k: "devOpsPorts", kind: "toggle", cfg: "launcher.devOps.ports", kw: "ports listening sockets who uses port localhost server kill" },
                { icon: "settings_suggest", label: "Services", k: "devOpsServices", kind: "toggle", cfg: "launcher.devOps.services", kw: "systemd services units systemctl start stop restart daemon" },
                { icon: "deployed_code", label: "Containers", k: "devOpsContainers", kind: "toggle", cfg: "launcher.devOps.containers", kw: "containers podman docker logs shell exec" },
                { icon: "mobile", label: "Phone through KDE Connect", k: "devOpsPhone", kind: "toggle", cfg: "launcher.devOps.phone", kw: "phone kde connect ring ping battery send file clipboard share link" }
            ] },
            { t: "Utilities", rows: [
                { icon: "password", label: "Password length", k: "passwordLength", kind: "step", min: 8, max: 64, step: 4, cfg: "launcher.utilities.passwordLength", fmt: v => `${v} characters`, kw: "password generator random length uuid developer" },
                { icon: "notifications_active", label: "Default reminder time", k: "reminderHour", kind: "step", min: 5, max: 12, cfg: "launcher.utilities.reminderHour", fmt: v => `${v < 10 ? "0" : ""}${v}:00`, kw: "reminder default time morning tomorrow remind me" }
            ] },
            { t: "Online", rows: [
                { icon: "translate", label: "Translate with Google", k: "onlineTranslate", kind: "toggle", cfg: "launcher.online.translate", kw: "translate translation language google" },
                { icon: "language", label: "Translate into", k: "onlineTranslateTo", kind: "choice", o: [["", "System language"], ["en", "English"], ["da", "Danish"], ["de", "German"], ["fr", "French"], ["es", "Spanish"], ["it", "Italian"], ["nl", "Dutch"], ["sv", "Swedish"], ["no", "Norwegian"], ["fi", "Finnish"], ["pl", "Polish"], ["pt", "Portuguese"], ["ja", "Japanese"], ["zh-CN", "Chinese"], ["ko", "Korean"]], cfg: "launcher.online.translateTo", dis: s => !s.v("onlineTranslate"), kw: "translate target language default" },
                { icon: "partly_cloudy_day", label: "Weather from wttr.in", k: "onlineWeather", kind: "toggle", cfg: "launcher.online.weather", kw: "weather wttr forecast temperature rain city place" },
                { icon: "menu_book", label: "Wiktionary definitions", k: "onlineDefine", kind: "toggle", cfg: "launcher.online.define", kw: "define dictionary meaning word" },
                { icon: "package_2", label: "Software packages", k: "onlinePackages", kind: "toggle", cfg: "launcher.online.packages", kw: "install package pacman aur flatpak apt dnf software" },
                { icon: "book", label: "GitHub", k: "onlineGithub", kind: "toggle", cfg: "launcher.online.github", kw: "github gh repos pull requests issues notifications" },
                { icon: "bookmark", label: "Bookmarks and history", k: "onlineBrowser", kind: "toggle", cfg: "launcher.online.browser", kw: "browser bookmarks history firefox zen chromium" },
                { icon: "speed", label: "Speed test", k: "onlineSpeedtest", kind: "toggle", cfg: "launcher.online.speedtest", kw: "speedtest internet speed bandwidth" },
                { icon: "movie", label: "Video downloads", k: "onlineVideos", kind: "toggle", cfg: "launcher.online.videos", kw: "download video audio youtube yt-dlp" }
            ] },
            { t: "System controls", rows: [
                { icon: "brightness_medium", label: "Brightness", k: "systemBrightness", kind: "toggle", cfg: "launcher.systemControls.brightness", kw: "brightness backlight dim brighter dimmer screen monitor ddcutil" },
                { icon: "brightness_low", label: "Lowest brightness", k: "systemLowestBrightness", kind: "step", min: 1, max: 30, unit: "%", cfg: "launcher.systemControls.lowestBrightness", dis: s => !s.v("systemBrightness"), kw: "brightness minimum lowest floor black" },
                { icon: "wifi", label: "Wi-Fi networks", k: "systemWifi", kind: "toggle", cfg: "launcher.systemControls.wifi", kw: "wifi wi-fi wireless networks join password" },
                { icon: "vpn_lock", label: "VPN and Tailscale", k: "systemVpn", kind: "toggle", cfg: "launcher.systemControls.vpn", kw: "vpn wireguard tailscale exit node tunnel" },
                { icon: "screen_record", label: "Screen recording", k: "systemRecording", kind: "toggle", cfg: "launcher.systemControls.recording", kw: "record screen recording video capture wf-recorder" },
                { icon: "movie", label: "Recordings folder", k: "systemRecordingFolder", kind: "text", mono: true, cfg: "launcher.systemControls.recordingFolder", placeholder: "~/Videos/Recordings", dis: s => !s.v("systemRecording"), kw: "recordings folder videos save location" }
            ] },
            { t: "Plugins", rows: [
                { icon: "low_priority", label: "Plugin results", k: "pluginRank", kind: "seg", o: [["first", "first"], ["mixed", "mixed"], ["last", "last"]], cfg: "launcher.plugins.rank", kw: "plugin results order rank first top priority above apps" },
                { kind: "w", w: "plugins", kw: "launcher plugins extensions add ons tools results programs" }
            ] },
            { t: "Aliases and hotkeys", rows: [
                { kind: "w", w: "shortcuts", list: "aliases", kw: "launcher aliases short names" },
                { kind: "w", w: "shortcuts", list: "hotkeys", kw: "launcher hotkeys global keys" }
            ] },
            { t: "Apps", rows: [
                { kind: "w", w: "chips", list: "starred", kw: "starred apps favourites" },
                { kind: "w", w: "chips", list: "hidden", kw: "hidden apps" },
                { kind: "w", w: "folders", kw: "app folders" },
                { kind: "w", w: "overrides", kw: "app icon overrides" }
            ] },
            { t: "AI", rows: [
                { icon: "auto_awesome", label: "Answers and rewriting", k: "aiOn", kind: "toggle", cfg: "launcher.ai.enabled", state: s => s.aiNote, kw: "ai assistant ask question answer chat llm ollama rewrite selected text grammar translate summarise" },
                { icon: "dns", label: "AI service", k: "aiBackend", kind: "choice", o: [["ollama", "Ollama, local"], ["claude", "Claude Code, online"], ["codex", "Codex, online"], ["openai", "OpenAI compatible, online"]], cfg: "launcher.ai.backend", dis: s => !s.v("aiOn"), kw: "ai backend provider ollama openai anthropic claude code codex chatgpt subscription plan api local" },
                { icon: "neurology", label: "AI model", k: "aiModel", kind: "choice", o: s => s.aiModels, cfg: "launcher.ai.model", dis: s => !s.v("aiOn"), state: s => s.aiModelNote, kw: "ai model llm qwen llama claude gpt" },
                { icon: "travel_explore", label: "Search the web", k: "aiWeb", kind: "toggle", cfg: "launcher.ai.webSearch", dis: s => !s.v("aiOn") || s.v("aiBackend") !== "claude" && s.v("aiBackend") !== "codex", kw: "ai web search internet browse current claude code codex" },
                { icon: "verified_user", label: "AI connection", kind: "button", btn: "Check", act: "aiCheck", state: s => s.aiCheckNote, dis: s => !s.v("aiOn"), kw: "ai check connection test sign in account claude codex chatgpt subscription" },
                { icon: "login", label: "AI account", kind: "button", btn: s => s.aiSignedIn ? "Sign out" : "Sign in", act: "aiAccount", state: s => s.aiAccountNote, dis: s => !s.v("aiOn") || s.v("aiBackend") !== "claude" && s.v("aiBackend") !== "codex", kw: "ai sign in out login logout account claude codex chatgpt subscription" },
                { icon: "key", label: "API key", k: "aiKey", kind: "secret", dis: s => !s.v("aiOn") || s.v("aiBackend") !== "openai", kw: "ai api key token secret openai" },
                { icon: "link", label: "Ollama address", k: "aiOllama", kind: "text", mono: true, cfg: "launcher.ai.ollamaAddress", placeholder: "http://localhost:11434", dis: s => !s.v("aiOn") || s.v("aiBackend") !== "ollama", kw: "ai ollama server address host port local network" },
                { icon: "link", label: "Server address", k: "aiAddress", kind: "text", mono: true, cfg: "launcher.ai.openaiAddress", state: s => s.aiAddressNote, dis: s => !s.v("aiOn") || s.v("aiBackend") !== "openai", kw: "ai api address url endpoint base url openrouter groq lm studio llama.cpp" }
            ] }
        ]
    },
    clipboard: {
        id: "clipboard", name: "Clipboard", icon: "content_paste",
        groups: [
            { rows: [
                { icon: "fiber_manual_record", label: "Save clipboard history", k: "clip", kind: "toggle", cfg: "clipboard.record", keys: "shell:panel.clipboard.toggle", extra: { icon: "delete_sweep", tip: "clear it all", act: "clearClip" }, kw: "clipboard history on off" },
                { icon: "format_list_numbered", label: "Items to keep", k: "clipMax", kind: "step", min: 50, max: 2000, step: 50, cfg: "clipboard.maxEntries", fmt: v => `${v}`, dis: s => !s.v("clip"), kw: "clipboard limits" },
                { icon: "event_repeat", label: "Keep history for", k: "clipDays", kind: "seg", o: [[0, "forever"], [1, "1 day"], [7, "1 week"], [30, "1 month"], [90, "3 months"]], cfg: "clipboard.keepDays", dis: s => !s.v("clip"), kw: "clipboard history time span days expire older" },
                { icon: "block", label: "Never save from", k: "clipIgnore", kind: "text", mono: true, cfg: "clipboard.ignoreApps", placeholder: "keepassxc, 1password", dis: s => !s.v("clip"), kw: "clipboard disabled applications password manager exclude ignore apps window class" },
                { icon: "keyboard_return", label: "Pressing Enter", k: "clipEnter", kind: "seg", o: [["paste", "paste"], ["copy", "copy"]], cfg: "clipboard.enterAction", dis: s => !s.v("clip"), kw: "clipboard primary action paste copy enter wtype" },
                { icon: "notes", label: "Max text size", k: "clipText", kind: "seg", o: [[262144, "256 KB"], [1048576, "1 MB"], [8388608, "8 MB"]], cfg: "clipboard.maxText", dis: s => !s.v("clip"), kw: "clipboard limits" },
                { icon: "image", label: "Largest image", k: "clipBlob", kind: "seg", o: [[8388608, "8 MB"], [33554432, "32 MB"], [134217728, "128 MB"]], cfg: "clipboard.maxBlob", dis: s => !s.v("clip"), kw: "clipboard limits" }
            ] },
            { t: "Import", rows: [
                { icon: "move_to_inbox", label: "Import from Clipse", kind: "button", btn: s => s.clipseWaiting ? "Import" : "Done", act: "importClipse", cfg: "clipboard.importClipse", state: s => s.clipseDetail, dis: s => !s.clipseWaiting, kw: "import clipse" }
            ] }
        ]
    },
    widgets: {
        id: "widgets", name: "Widgets", icon: "widgets",
        groups: [
            { rows: [
                { icon: "widgets", label: "Show on desktop", k: "widgetsOn", kind: "toggle", cfg: "widgets.enabled", kw: "desktop widgets on screen wallpaper glass drag move size clock calendar" },
                { icon: "visibility", label: "When to show", k: "widgetsShown", kind: "seg", o: [["always", "always"], ["empty", "empty desktop only"]], cfg: "widgets.shown", dis: s => !s.v("widgetsOn"), kw: "desktop widgets hide windows empty workspace" }
            ] },
            { t: "On the desktop", rows: [
                { kind: "w", w: "widgetPicker", layer: [
                    { icon: "schedule", label: "Clock", k: "widgetClock", kind: "toggle", cfg: "widgets.clock", dis: s => !s.v("widgetsOn"), kw: "desktop widget clock time big calendar month" },
                    { icon: "music_note", label: "Now playing", k: "widgetMedia", kind: "toggle", cfg: "widgets.media", dis: s => !s.v("widgetsOn"), kw: "desktop widget media music player" },
                    { icon: "partly_cloudy_day", label: "Weather", k: "widgetWeather", kind: "toggle", cfg: "widgets.weather", dis: s => !s.v("widgetsOn"), kw: "desktop widget weather temperature" },
                    { icon: "memory", label: "System", k: "widgetSystem", kind: "toggle", cfg: "widgets.system", dis: s => !s.v("widgetsOn"), kw: "desktop widget cpu memory ram load" },
                    { icon: "speed", label: "AI limits", k: "widgetLimits", kind: "toggle", cfg: "widgets.limits", dis: s => !s.v("widgetsOn"), kw: "desktop widget ai agent limits claude antigravity codex quota" },
                    { icon: "construction", label: "Build queue", k: "widgetBuildQueue", kind: "toggle", cfg: "widgets.buildQueue", dis: s => !s.v("widgetsOn"), kw: "desktop widget build queue buildq buildwatch cargo gradle jobs progress" },
                    { icon: "play_circle", label: "GitHub Actions", k: "widgetActionRuns", kind: "toggle", cfg: "widgets.actionRuns", dis: s => !s.v("widgetsOn"), kw: "desktop widget github actions workflow runs ci progress eta" },
                    { icon: "alarm", label: "Reminders", k: "widgetReminders", kind: "toggle", cfg: "widgets.reminders", dis: s => !s.v("widgetsOn"), kw: "desktop widget reminders diablo countdown timer alarm due" }
                ] }
            ] },
            { t: "Build queue", rows: [
                { icon: "link", label: "Build queue address", k: "buildQueueUrl", kind: "text", mono: true, placeholder: "Automatic", cfg: "widgets.buildQueueUrl", dis: s => !s.v("widgetsOn") || !s.v("widgetBuildQueue"), kw: "desktop widget build queue buildwatch server url" }
            ] },
            { t: "GitHub Actions", rows: [
                { icon: "book", label: "Repositories", k: "actionRepos", kind: "text", mono: true, placeholder: "Automatic", cfg: "widgets.actionRepos", bad: s => !repoNames(s.v("actionRepos")).every(isRepo), state: s => repoNames(s.v("actionRepos")).every(isRepo) ? "" : "write each one as owner/name", dis: s => !s.v("widgetsOn") || !s.v("widgetActionRuns"), kw: "desktop widget github actions repos watch workflow runs" }
            ] },
            { t: "Edit widget", rows: [
                { icon: "auto_awesome", label: "Claude model", k: "widgetEditClaudeModel", kind: "text", mono: true, placeholder: "off", cfg: "widgets.edit.claudeModel", dis: s => !s.v("widgetsOn"), kw: "edit widget ai claude opus sonnet model feedback" },
                { icon: "tune", label: "Claude effort", k: "widgetEditClaudeEffort", kind: "choice", o: ["low", "medium", "high", ["xhigh", "extra high"], "max"], cfg: "widgets.edit.claudeEffort", dis: s => !s.v("widgetsOn") || !String(s.v("widgetEditClaudeModel") || "").trim(), kw: "edit widget ai claude effort thinking level" },
                { icon: "auto_awesome", label: "Gemini model", k: "widgetEditGeminiModel", kind: "text", mono: true, placeholder: "off", cfg: "widgets.edit.geminiModel", dis: s => !s.v("widgetsOn"), kw: "edit widget ai gemini neon antigravity model feedback" },
                { icon: "tune", label: "Gemini thinking", k: "widgetEditGeminiEffort", kind: "choice", o: ["low", "medium", "high", ["xhigh", "extra high"]], cfg: "widgets.edit.geminiEffort", dis: s => !s.v("widgetsOn") || !String(s.v("widgetEditGeminiModel") || "").trim(), kw: "edit widget ai gemini thought effort level" }
            ] }
        ]
    },
    modes: {
        id: "modes", name: "Modes", icon: "tune",
        groups: [
            { rows: [
                { kind: "w", w: "modes", kw: "modes focus work play stream sleep" }
            ] },
            { t: "Do not disturb", rows: [
                { icon: "do_not_disturb_on", label: "Do not disturb", k: "dnd", kind: "toggle", cfg: "notifications.quiet", state: s => s.quietNote, kw: "dnd focus", layer: [
                    { icon: "timer_off", label: "Silence ends", k: "dndUntil", kind: "choice", o: ["in an hour", "at 18:00", "tomorrow", ["off by hand", "when turned off"]], cfg: "notifications.quietUntil", state: s => s.quietEndsNote },
                    { icon: "alarm", label: "Let alarms through", k: "dndAlarms", kind: "toggle", cfg: "notifications.letAlarms", kw: "do not disturb alarms timers ring" },
                    { icon: "priority_high", label: "Let urgent ones through", k: "dndUrgent", kind: "toggle", cfg: "notifications.criticalThrough", kw: "do not disturb critical important notification" }
                ] },
                { icon: "bedtime", label: "Quiet every night", k: "dndNightly", kind: "toggle", cfg: "notifications.nightly", state: s => s.nightWindow, kw: "do not disturb schedule" },
                { icon: "bedtime", label: "Quiet from", k: "nightFrom", kind: "slider", min: 0, max: 1425, step: 15, fmtS: (s, v) => s.minuteText(v), cfg: "notifications.nightFrom", dis: s => !s.v("dndNightly"), kw: "do not disturb schedule night start sleep" },
                { icon: "wb_twilight", label: "Quiet until", k: "nightTo", kind: "slider", min: 0, max: 1425, step: 15, fmtS: (s, v) => s.minuteText(v), cfg: "notifications.nightTo", dis: s => !s.v("dndNightly"), kw: "do not disturb schedule night end morning" }
            ] }
        ]
    },
    clock: {
        id: "clock", name: "Clock", icon: "schedule",
        groups: [
            { t: "Alarms", rows: [
                { icon: "snooze", label: "Snooze length", k: "snooze", kind: "step", min: 1, max: 30, unit: " min", cfg: "clock.snoozeMinutes", kw: "alarms" },
                { icon: "notifications_active", label: "Ring for", k: "ring", kind: "step", min: 1, max: 60, unit: " min", cfg: "clock.ringMinutes", kw: "alarms ring length" },
                { icon: "update", label: "Missed alarm window", k: "catchUp", kind: "step", min: 0, max: 240, step: 15, unit: " min", cfg: "clock.catchUpMinutes", state: s => s.v("catchUp") ? "rings late after sleep" : "missed means missed", kw: "alarms catch-up" },
                { icon: "hourglass", label: "Timers at once", k: "timerMax", kind: "step", min: 1, max: 12, cfg: "clock.timerMax", fmt: v => `${v}`, kw: "timer limits" },
                { icon: "alarm", label: "Alarms at once", k: "alarmMax", kind: "step", min: 1, max: 20, cfg: "clock.alarmMax", fmt: v => `${v}`, kw: "alarm limits" }
            ] },
            { t: "Other time zones", rows: [
                { kind: "w", w: "clocks", kw: "world clocks" }
            ] },
            { t: "Calendar", rows: [
                { icon: "swipe", label: "Swipe right in calendar", k: "rightForward", kind: "seg", o: [[true, "forward"], [false, "back"]], cfg: "calendar.rightGoesForward", kw: "calendar scroll direction" }
            ] },
            { t: "Weather", rows: [
                { icon: "partly_cloudy_day", label: "Show weather", k: "weatherShow", kind: "toggle", cfg: "weather.show", state: s => s.v("weatherShow") ? "beside the clock in the island" : "off", kw: "weather temperature forecast island" },
                { icon: "location_on", label: "Weather location", k: "weatherPlace", kind: "text", cfg: "weather.location", placeholder: "Automatic", places: true, state: s => s.weatherPlaceState, bad: s => s.weatherPlaceTrouble !== "", offer: s => placeOffer(s), dis: s => !s.v("weatherShow"), kw: "weather location town city" },
                { icon: "thermostat", label: "Temperature units", k: "weatherUnits", kind: "seg", o: [["metric", "°C"], ["imperial", "°F"]], cfg: "weather.units", dis: s => !s.v("weatherShow"), kw: "weather units celsius fahrenheit temperature" },
                { icon: "update", label: "Refresh every", k: "weatherMinutes", kind: "step", min: 5, max: 180, step: 5, unit: " min", cfg: "weather.minutes", dis: s => !s.v("weatherShow"), kw: "weather refresh interval" }
            ] },
            { t: "Ask", rows: [
                { icon: "smart_toy", label: "Helper command", k: "cloud", kind: "text", mono: true, cfg: "clock.cloud", kw: "clock ai helper command" },
                { icon: "timer", label: "Helper wait time", k: "cloudSeconds", kind: "step", min: 10, max: 600, step: 10, unit: " s", cfg: "clock.cloudSeconds" }
            ] }
        ]
    },
    screentime: {
        id: "screentime", name: "Screen time", icon: "hourglass_bottom",
        groups: [
            { t: "Today", rows: [
                { kind: "w", w: "usage", kw: "screen time usage today" }
            ] },
            { t: "Limits", rows: [
                { icon: "hourglass_bottom", label: "Daily limit", k: "capHours", kind: "step", min: 1, max: 16, unit: " h", cfg: "usage.capHours", state: s => `${s.usedLabel} so far`, kw: "screen time cap" },
                { icon: "filter_b_and_w", label: "Grey screen at limit", k: "greyCap", kind: "toggle", cfg: "usage.greyAtCap" },
                { icon: "self_improvement", label: "Break reminders", k: "breaks", kind: "toggle", cfg: "usage.breaks", state: s => s.v("breaks") ? `a nudge every ${s.v("breakEvery")} min` : "off", layer: [
                    { icon: "timer", label: "Remind every", k: "breakEvery", kind: "step", min: 15, max: 120, step: 5, unit: " min", cfg: "usage.breakEvery" }
                ] }
            ] }
        ]
    },
    keyboard: {
        id: "keyboard", name: "Keyboard", icon: "keyboard",
        groups: [
            { rows: [
                { kind: "w", w: "kbLayouts", kw: "keyboard layout" },
                { icon: "keyboard_tab", label: "Key repeat delay", k: "kbDelay", kind: "slider", min: 150, max: 800, step: 10, fmt: v => `${v} ms`, kw: "key repeat delay" },
                { icon: "fast_forward", label: "Key repeat speed", k: "kbRate", kind: "slider", min: 10, max: 60, fmt: v => `${v}/s`, kw: "key repeat rate" }
            ] },
            { t: "Hotkey sheet", rows: [
                { icon: "keyboard_alt", label: "Show keyboard layout", k: "sheetBoard", kind: "toggle", cfg: "cheatsheet.board", keys: "shell:panel.hotkeys.toggle", kw: "hotkey sheet" },
                { icon: "keyboard", label: "Keyboard layout", k: "sheetKeyboard", kind: "choice", o: [["iso", "ISO"], ["ansi", "ANSI"], ["file", "Custom"]], cfg: "cheatsheet.keyboard", dis: s => !s.v("sheetBoard"), kw: "hotkey sheet keyboard via import iso ansi custom" },
                { kind: "w", w: "via", kw: "via file import keyboard layout" },
                { icon: "description", label: "Shortcuts file", k: "bindsFile", kind: "path", ro: true, kw: "hotkey sheet layout file" }
            ] }
        ]
    },
    shortcuts: {
        id: "shortcuts", name: "Shortcuts", icon: "keyboard_command_key",
        groups: [
            { t: "Shell", rows: [
                { kind: "w", w: "keys", set: "shell", kw: "keybinds shortcuts hotkeys" }
            ] },
            { t: "In files", rows: [
                { kind: "w", w: "keys", set: "files", kw: "files shortcuts" }
            ] }
        ]
    },
    pointer: {
        id: "pointer", name: "Pointer", icon: "mouse",
        groups: [
            { rows: [
                { icon: "mouse", label: "Mouse speed", k: "mouseSpeed", kind: "slider", min: -1, max: 1, step: 0.05, fmt: signed, kw: "mouse speed" },
                { icon: "swipe_vertical", label: "Natural mouse scrolling", k: "mouseNatural", kind: "toggle", kw: "mouse wheel reverse scroll direction" },
                { icon: "touchpad_mouse", label: "Touchpad speed", k: "padSpeed", kind: "slider", min: -1, max: 1, step: 0.05, fmt: signed, away: s => !s.touchpads.length, state: s => s.touchpads.length ? s.touchpads.map(t => t.label).join(" · ") : "no touchpad here", dis: s => !s.touchpads.length, kw: "touchpad speed" },
                { icon: "swipe_vertical", label: "Natural scrolling", k: "naturalScroll", kind: "toggle", away: s => !s.touchpads.length, kw: "touchpad scroll direction" },
                { icon: "touch_app", label: "Tap to click", k: "tapClick", kind: "toggle", away: s => !s.touchpads.length, kw: "touchpad" }
            ] }
        ]
    },
    tablet: {
        id: "tablet", name: "Tablet", icon: "tablet", away: s => !s.hasTouch,
        groups: [
            { t: "Touch", rows: [
                { icon: "border_left", label: "Finger-sized edges", k: "touchEdges", kind: "toggle", cfg: "control.touchEdges" },
                { icon: "gesture", label: "Gesture feel", k: "gestureFeel", kind: "seg", o: [[0.15, "light"], [0.25, "balanced"], [0.4, "firm"]], cfg: "control.pullCommit" }
            ] },
            { t: "Tablet", rows: [
                { icon: "keyboard_hide", label: "Show keyboard when folded", k: "autoKeyboard", kind: "toggle", cfg: "tablet.autoKeyboard" },
                { icon: "vertical_align_bottom", label: "Keyboard reserves space", k: "docked", kind: "toggle", cfg: "tablet.docked", state: s => s.v("docked") ? "windows move up" : "floats over them", dis: s => !s.v("autoKeyboard") },
                { icon: "height", label: "Keyboard height", k: "boardHeight", kind: "slider", min: 0.25, max: 0.5, step: 0.01, fmt: pct, cfg: "tablet.height", dis: s => !s.v("autoKeyboard") },
                { icon: "repeat", label: "Held keys repeat", k: "boardRepeat", kind: "toggle", cfg: "tablet.repeat", state: s => s.repeatDetail, dis: s => !s.v("autoKeyboard"), kw: "key repeat" }
            ] }
        ]
    },
    pen: {
        id: "pen", name: "Pen", icon: "stylus_note", away: s => !s.hasPen,
        groups: [
            { rows: [
                { icon: "stylus", label: "Use pen", k: "pen", kind: "toggle", cfg: "pen.enabled", state: s => s.v("pen") ? s.penName : "off", kw: "pen device" },
                { icon: "monitor", label: "Pen screen", k: "penScreen", kind: "seg", o: s => s.screensOn.concat(["all"]), dis: s => !s.v("pen"), kw: "pen area mapping" },
                { icon: "aspect_ratio", label: "Keep pen proportions", k: "aspectLock", kind: "toggle", cfg: "pen.aspectLock", dis: s => !s.v("pen"), kw: "pen aspect lock" },
                { icon: "radio_button_unchecked", label: "Lower pen button", k: "penBtn1", kind: "choice", o: ["right click", "middle click", "erase", "nothing"], cfg: "pen.lowerButton", state: s => s.penButtonNote, dis: s => !s.v("pen"), kw: "pen buttons" },
                { icon: "radio_button_checked", label: "Upper pen button", k: "penBtn2", kind: "choice", o: ["right click", "middle click", "erase", "nothing"], cfg: "pen.upperButton", state: s => s.penButtonNote, dis: s => !s.v("pen"), kw: "pen buttons" }
            ] }
        ]
    },
    battery: {
        id: "battery", name: "Battery", icon: "battery_5_bar", off: s => !s.hasBattery, away: s => !s.hasBattery,
        groups: [
            { rows: [
                { kind: "w", w: "battery", kw: "battery charge health history" }
            ] },
            { t: "Charging", rows: [
                { icon: "battery_charging_80", label: "Limit battery charge", k: "chargeLimit", kind: "toggle", cfg: "battery.holdCharge", state: s => s.chargeTrouble, dis: s => !s.chargeSupported, kw: "charge limit" },
                { icon: "battery_full", label: "Stop charging at", k: "chargeMax", kind: "slider", cfg: "battery.holdAt", min: 60, max: 100, step: 5, fmt: v => `${v}%`, dis: s => !s.v("chargeLimit") || !s.chargeSupported, kw: "charge limit" },
                { icon: "battery_alert", label: "Low battery warning", k: "lowWarn", kind: "slider", cfg: "battery.warnAt", min: 5, max: 30, fmt: v => `${v}%`, kw: "low battery warning" },
                { icon: "battery_0_bar", label: "At 5% battery", k: "lowAction", kind: "choice", cfg: "battery.nearlyEmpty", o: ["sleep", "hibernate", ["nothing", "do nothing"]], unavailable: s => s.hibernatePossible ? [] : ["hibernate"], state: s => s.hibernatePossible ? "" : "hibernate needs swap and a resume setup", kw: "low battery" }
            ] }
        ]
    },
    powermode: {
        id: "powermode", name: "Power and lid", icon: "bolt",
        groups: [
            { rows: [
                { icon: "bolt", label: "Power mode", k: "profile", kind: "seg", o: s => s.profileChoices, state: s => s.profileTrouble, dis: s => s.profileChoices.length === 0, kw: "power profile performance" }
            ] },
            { t: "Lid", away: s => !s.hasLid, rows: [
                { icon: "laptop", label: "On battery", k: "lidBattery", kind: "choice", cfg: "power.lid.onBattery", o: [["suspend", "sleep"], "hibernate", "lock", ["nothing", "do nothing"]], unavailable: s => s.hibernatePossible ? [] : ["hibernate"], state: s => s.hibernatePossible ? "" : "hibernate needs swap and a resume setup", kw: "lid close action sleep suspend" },
                { icon: "power", label: "Plugged in", k: "lidPlugged", kind: "choice", cfg: "power.lid.pluggedIn", o: [["suspend", "sleep"], "lock", ["nothing", "do nothing"]], kw: "lid close action sleep suspend" },
                { icon: "monitor", label: "With external screens", k: "lidDocked", kind: "choice", cfg: "power.lid.docked", o: [["nothing", "do nothing"], "lock", ["suspend", "sleep"]], kw: "lid close action docked sleep suspend" }
            ] }
        ]
    },
    lock: {
        id: "lock", name: "Lock and idle", icon: "lock",
        groups: [
            { t: "Lock screen", rows: [
                { icon: "blur_on", label: "Background blur", k: "lockBlur", kind: "slider", min: 0, max: 1, step: 0.05, fmt: pct, cfg: "lock.blur", kw: "lock screen look" },
                { icon: "brightness_4", label: "Background dim", k: "lockDim", kind: "slider", min: 0, max: 1, step: 0.05, fmt: pct, cfg: "lock.dim", kw: "lock screen look" },
                { icon: "filter_b_and_w", label: "Fade to grey", k: "lockDesat", kind: "slider", min: 0, max: 1, step: 0.05, fmt: pct, cfg: "lock.desaturate", kw: "lock screen look" },
                { icon: "schedule", label: "Lock screen clock", k: "lockClock", kind: "seg", o: [["row", "one line"], ["stacked", "two lines"]], cfg: "lock.clockLayout", kw: "lock screen look clock stacked" },
                { icon: "lock", label: "Test lock screen", kind: "button", btn: "Lock", act: "lockNow" }
            ] },
            { t: "When idle", rows: [
                { kind: "fact", name: "idleNote", text: s => idleNote(s) },
                { icon: "lock_clock", label: "Lock after", k: "idleLock", kind: "choice", o: ["1 min", "5 min", "15 min", "never"], cfg: "idle.lock", held: s => idleHeld(s, "lock"), kw: "auto-lock idle" },
                { icon: "monitor", label: "Screens off after", k: "idleOff", kind: "choice", o: ["5 min", "10 min", "30 min", "never"], cfg: "idle.screensOff", held: s => idleHeld(s, "screensOff"), kw: "screen-off idle" },
                { icon: "bedtime", label: "Sleep after", k: "idleSuspend", kind: "choice", away: s => !s.hasBattery && !s.idleHandled, o: ["15 min", "30 min", "1 h", "never"], cfg: "idle.sleep", held: s => idleHeld(s, "sleep"), kw: "suspend idle" }
            ] }
        ]
    },
    defaults: {
        id: "defaults", name: "Default apps", icon: "open_in_new",
        groups: [
            { rows: [
                { icon: "public", label: "Web browser", k: "defBrowser", kind: "choice", o: s => s.appsFor("defBrowser"), state: s => s.defaultNote("defBrowser"), kw: "default apps browser" },
                { icon: "folder", label: "File manager", k: "defFiles", kind: "choice", o: s => s.appsFor("defFiles"), state: s => s.defaultNote("defFiles"), kw: "default apps" },
                { icon: "terminal", label: "Terminal", k: "defTerm", kind: "choice", o: s => s.appsFor("defTerm"), state: s => s.defaultNote("defTerm"), kw: "default apps" },
                { icon: "mail", label: "Mail", k: "defMail", kind: "choice", o: s => s.appsFor("defMail"), state: s => s.defaultNote("defMail"), kw: "default apps" },
                { icon: "image", label: "Pictures", k: "defImages", kind: "choice", o: s => s.appsFor("defImages"), state: s => s.defaultNote("defImages"), kw: "default apps" },
                { icon: "movie", label: "Video", k: "defVideo", kind: "choice", o: s => s.appsFor("defVideo"), state: s => s.defaultNote("defVideo"), kw: "default apps" }
            ] }
        ]
    },
    startup: {
        id: "startup", name: "Startup apps", icon: "login",
        groups: [
            { rows: [
                { kind: "w", w: "startup", kw: "startup apps autostart boot login sign-in" }
            ] }
        ]
    },
    files: {
        id: "files", name: "Files", icon: "folder",
        groups: [
            { rows: [
                { icon: "view_module", label: "Files view", k: "filesView", kind: "seg", o: ["icons", "list"], cfg: "files.view", kw: "files app view" },
                { icon: "sort", label: "Sort by", k: "filesSort", kind: "seg", o: FILES_SORTS, cfg: "files.sort", kw: "files sort date newest oldest size biggest name type" },
                { icon: "swap_vert", label: "Sort order", k: "filesReversed", kind: "seg", o: s => filesOrders(s.v("filesSort")), cfg: "files.reversed", kw: "files sort order direction reverse oldest smallest z to a" },
                { icon: "visibility_off", label: "Hidden files", k: "filesHidden", kind: "toggle", cfg: "files.hidden", keys: "files:hidden", kw: "files hidden" },
                { icon: "markdown", label: "Markdown", k: "filesMarkdown", kind: "seg", o: [["rendered", "formatted"], ["raw", "plain text"]], cfg: "files.markdown", kw: "files previews" },
                { icon: "zoom_in", label: "Files zoom", k: "filesZoom", kind: "slider", min: s => s.filesZoomRange[0], max: s => s.filesZoomRange[1], step: 0.1, fmt: v => `${v.toFixed(1)}×`, cfg: "files.zoom", kw: "files previews" }
            ] }
        ]
    },
    terminal: {
        id: "terminal", name: "Terminal", icon: "terminal",
        groups: [
            { rows: [
                { icon: "font_download", label: "Terminal font", k: "termFont", kind: "choice", o: s => s.monoFonts, cfg: "files.terminal.font", kw: "files terminal font" },
                { icon: "table_rows", label: "Terminal rows", k: "termRows", kind: "step", min: 6, max: 40, cfg: "files.terminal.rows", fmt: v => `${v}`, kw: "files terminal size" },
                { icon: "vertical_align_top", label: "Terminal history", k: "termScroll", kind: "step", min: 1000, max: 50000, step: 1000, cfg: "files.terminal.scrollback", fmt: v => `${v}`, kw: "files terminal scrollback" },
                { icon: "format_paint", label: "Terminal colours", k: "termColours", kind: "seg", o: ["one dark", ["theme", "match theme"]], cfg: "files.terminal.palette", kw: "files terminal colours" }
            ] }
        ]
    },
    capture: {
        id: "capture", name: "Capture", icon: "screenshot_region",
        groups: [
            { t: "Screenshots", rows: [
                { icon: "folder", label: "Screenshots folder", k: "shotDir", kind: "path", cfg: "picker.dir", kw: "screenshots folder" },
                { icon: "folder_copy", label: "Extra screenshot folders", k: "shotFolders", kind: "text", mono: true, cfg: "launcher.latest.screenshotFolders", placeholder: "~/Pictures/Shots, ~/Documents/Captures", kw: "screenshots folders search more" },
                { icon: "edit", label: "Screenshot editor", k: "shotEditor", kind: "text", mono: true, cfg: "picker.editor", placeholder: "just save it", kw: "screenshots editor" },
                { icon: "highlight_alt", label: "Screenshot outline", k: "outline", kind: "step", min: 0, max: 6, unit: " px", cfg: "picker.outline", kw: "screenshots outline" }
            ] },
            { t: "Streaming", rows: [
                { icon: "cast", label: "Streamer mode", k: "stream", kind: "toggle", cfg: "stream.enabled", layer: [
                    { icon: "monitor", label: "Show band on", k: "streamScreen", kind: "choice", o: s => s.monitorNames, cfg: "stream.screen" },
                    { icon: "height", label: "Band height", k: "streamHeight", kind: "slider", min: 200, max: 600, step: 20, fmt: v => `${v} px`, cfg: "stream.height" }
                ] },
                { kind: "w", w: "obs", kw: "obs connection websocket" }
            ] }
        ]
    },
    region: {
        id: "region", name: "Language", icon: "language",
        groups: [
            { t: "Time", rows: [
                { icon: "schedule", label: "24-hour clock", k: "clock24", kind: "toggle", cfg: "region.clock24", state: s => s.timeExample, kw: "time format" },
                { icon: "calendar_today", label: "Date format", k: "dateFormat", kind: "choice", o: s => s.dateChoices, cfg: "region.dateFormat", kw: "date format" },
                { icon: "date_range", label: "Week starts on", k: "firstDay", kind: "seg", o: [["locale", "system"], ["monday", "Mon"], ["sunday", "Sun"], ["saturday", "Sat"]], cfg: "region.firstDay", kw: "first day of the week calendar monday sunday saturday" },
                { icon: "tag", label: "Week numbers", k: "weekNumbers", kind: "toggle", cfg: "region.weekNumbers", state: s => s.v("weekNumbers") ? "ISO week beside each row" : "off", kw: "calendar week number iso" },
                { icon: "my_location", label: "Automatic time zone", k: "autoZone", kind: "toggle", cfg: "region.autoZone", state: s => s.autoZoneDetail, kw: "time zone" },
                { icon: "public", label: "Time zone", k: "zone", kind: "choice", o: s => s.zoneChoices, dis: s => s.v("autoZone") && !s.zoneSuggested, state: s => s.zoneSuggested ? `the network puts you in ${s.zoneSuggested} · pick it to switch` : s.v("autoZone") ? "set from the network" : "password needed", kw: "time zone" }
            ] },
            { t: "Language", rows: [
                { icon: "translate", label: "Language", k: "lang", kind: "choice", o: s => s.languageChoices, state: s => "password needed · at next sign-in", kw: "language" },
                { icon: "payments", label: "Regional formats", k: "region", kind: "choice", o: s => s.formatChoices, state: s => [s.moneyExample, "at next sign-in"].filter(Boolean).join(" · "), kw: "region numbers currency" }
            ] }
        ]
    },
    access: {
        id: "access", name: "Accessibility", icon: "accessibility_new",
        groups: [
            { rows: [
                { icon: "animation", label: "Less motion", k: "reduceMotion", kind: "toggle", cfg: "access.lessMotion", kw: "accessibility reduce motion" },
                { icon: "format_size", label: "Larger text", k: "largerText", kind: "toggle", cfg: "access.largerText", kw: "accessibility larger text" },
                { icon: "contrast", label: "More contrast", k: "contrast", kind: "toggle", cfg: "access.moreContrast", kw: "accessibility contrast" }
            ] }
        ]
    },
    updates: {
        id: "updates", name: "Updates", icon: "system_update_alt",
        groups: [
            { rows: [
                { kind: "w", w: "update", kw: "updates check download restart" },
                { icon: "alt_route", label: "Update channel", k: "updChannel", kind: "seg", o: [["stable", "stable"], ["main", "newest"]], cfg: "updates.channel", dis: s => !["", "main"].includes(s.v("branch")), state: s => ["", "main"].includes(s.v("branch")) ? "" : `follows ${s.v("branch")}`, kw: "updates channel stable main" },
                { icon: "commit", label: "Update branch", k: "branch", kind: "choice", o: s => s.branches, cfg: "updates.branch", kw: "updates branch" },
                { icon: "cloud", label: "Update source", k: "remote", kind: "text", mono: true, cfg: "updates.remote", kw: "updates remote" },
                { icon: "update", label: "Check every", k: "updEvery", kind: "step", min: 5, max: 240, step: 5, unit: " min", cfg: "updates.interval", kw: "updates interval" }
            ] },
            { t: "The system", rows: [
                { icon: "memory", label: "Check kernel every", k: "kernelEvery", kind: "step", min: 0, max: 1440, step: 60, unit: " min", cfg: "packages.interval", state: s => s.v("kernelEvery") ? "the island says when Linux updates" : "never looks", kw: "kernel linux update pacman checkupdates apt dnf zypper system" },
                { icon: "terminal", label: "Update command", k: "upgradeCmd", kind: "text", mono: true, cfg: "packages.upgrade", kw: "system update command pacman yay paru apt dnf zypper" }
            ] }
        ]
    },
    shell: {
        id: "shell", name: "Shell", icon: "terminal",
        groups: [
            { t: "Behaviour", rows: [
                { icon: "keyboard_tab", label: "Tab completion", k: "tabComplete", kind: "toggle" },
                { icon: "edit_document", label: "Edit Hyprland files", k: "sourceEdits", kind: "toggle", cfg: "sourceEdits.acknowledged", state: s => s.v("sourceEdits") ? "only its own include" : "hands off", kw: "permission to edit hyprland files" },
                { icon: "password", label: "Ask for passwords", k: "polkitAgent", kind: "toggle", cfg: "polkit.agent", state: s => s.polkitNote, kw: "polkit password prompt authentication agent pkexec admin" }
            ] },
            { t: "Quick settings", rows: [
                { icon: "tune", label: "Hidden controls", k: "quickHidden", kind: "board", cfg: "quick.hidden", fmt: v => controlNames(v) || "none", kw: "quick controls panel tiles switches sliders show hide remove wifi bluetooth sound power vpn record microphone volume brightness night light" },
                { icon: "swap_vert", label: "Order of controls", k: "quickOrder", kind: "board", cfg: "quick.order", fmt: v => controlNames(v.split(" ").slice(0, 3).join(" ")), kw: "quick controls panel arrange move sort tiles switches" },
                { icon: "donut_large", label: "Open as an arc", k: "arcEdge", kind: "toggle", cfg: "arc.enabled", kw: "arc pie radial quick controls right edge panel" },
                { icon: "splitscreen_top", label: "Sliders", k: "quickSliders", kind: "seg", o: ["top", "bottom"], cfg: "quick.sliders", state: s => s.v("arcEdge") ? "only in the panel" : "", dis: s => s.v("arcEdge"), kw: "quick controls volume brightness night light levels above below" },
                { icon: "right_panel_open", label: "Open from the edge", k: "quickEdge", kind: "toggle", cfg: "quick.edge", state: s => s.v("arcEdge") ? "only in the panel" : "", dis: s => s.v("arcEdge"), kw: "quick controls panel right edge hover swipe" },
                { icon: "height", label: "Length along the edge", k: "quickEdgeLength", kind: "slider", min: 0.1, max: 1, step: 0.05, fmt: v => `${Math.round(v * 100)}%`, cfg: "screen.grabFraction", state: s => !s.v("arcEdge") && !s.v("quickEdge") ? "the edge is off" : "", dis: s => !s.v("arcEdge") && !s.v("quickEdge"), kw: "quick controls arc right edge grab strip area" },
                { icon: "timer", label: "Stay after a volume change", k: "quickLinger", kind: "slider", min: 0, max: 5000, step: 200, fmt: v => v > 0 ? `${(v / 1000).toFixed(1)} s` : "never opens", cfg: "screen.linger", state: s => s.v("arcEdge") ? "only in the panel" : "", dis: s => s.v("arcEdge"), kw: "quick controls panel volume brightness level popup osd linger seconds" },
                { icon: "volume_up", label: "Arc sounds", k: "arcSounds", kind: "toggle", cfg: "arc.sounds", state: s => s.v("arcEdge") ? "" : "only on the arc", dis: s => !s.v("arcEdge"), kw: "arc feedback clicks ticks sounds" },
                { icon: "open_in_full", label: "Arc size", k: "arcSize", kind: "slider", min: 1, max: 2, step: 0.1, fmt: v => `${Math.round(v * 100)}%`, cfg: "arc.size", state: s => s.v("arcEdge") ? "" : "only on the arc", dis: s => !s.v("arcEdge"), kw: "arc size bigger larger scale" }
            ] },
            { t: "Recent changes", rows: [
                { kind: "w", w: "recent", kw: "recent changes undo history" }
            ] },
            { t: "Do it now", rows: [
                { icon: "refresh", label: "Reload desktop", kind: "button", btn: "Reload", act: "reload", kw: "shell actions" },
                { icon: "rule", label: "Window rules", kind: "button", btn: "Reload", act: "rules", kw: "shell actions window rules" },
                { icon: "sync", label: "Reload Hyprland settings", kind: "button", btn: "Reload", act: "reread", kw: "shell actions re-read compositor" }
            ] },
            { t: "Keep a copy", rows: [
                { icon: "upload", label: "Export settings", kind: "button", btn: "Export", act: "exportCfg", kw: "backup export" },
                { icon: "download", label: "Restore settings", kind: "button", btn: "Restore", act: "importCfg", kw: "backup import restore" }
            ] },
            { t: "Where things live", rows: [
                { icon: "settings", label: "Settings file", k: "cfgPath", kind: "path", ro: true, kw: "config file" },
                { icon: "folder_data", label: "Saved state file", k: "statePath", kind: "path", ro: true, kw: "state folder" }
            ] }
        ]
    },
    about: {
        id: "about", name: "About", icon: "info",
        groups: [
            { rows: [
                { kind: "w", w: "changes", kw: "what’s new changelog" },
                { kind: "w", w: "about", kw: "device info about version compositor source design notes" }
            ] },
            { t: "New here", rows: [
                { icon: "tour", label: "Welcome tour", kind: "button", btn: "Start", act: "tour", kw: "tour welcome guide introduction onboarding first run help start" }
            ] }
        ]
    }
};

const CATS = [
    { id: "connections", subs: ["wifi", "bluetooth", "wired", "vpn"] },
    { id: "sound", subs: ["output", "mic", "mixer", "notifications", "alerts"] },
    { id: "display", subs: ["screens", "light"] },
    { id: "look", subs: ["colour", "wallpaper", "type", "shape"] },
    { id: "desktop", subs: ["sidebar", "widgets", "windows", "launcher", "clipboard"] },
    { id: "focus", subs: ["modes", "clock", "screentime"] },
    { id: "input", subs: ["keyboard", "shortcuts", "pointer", "tablet", "pen"] },
    { id: "power", subs: ["battery", "powermode", "lock"] },
    { id: "apps", subs: ["defaults", "startup", "files", "terminal", "capture"] },
    { id: "system", subs: ["region", "access", "updates", "shell", "about"] }
];

const PAGES = [];
const PAGE_BY_ID = Object.create(null);
const ROWS = [];
const ROW_BY_KEY = Object.create(null);

function idleNote(s) {
    if (!s.idleHandled)
        return "";
    if (!s.idleRead)
        return `${s.idleHandler} sets these times.`;
    const read = s.idleTimes && Object.keys(s.idleTimes).some(k => s.idleTimes[k] !== null);
    return read ? `${s.idleHandler} sets these times. Change them in its config.` : `${s.idleHandler} sets these times. The shell cannot read them, so they are not shown.`;
}

function idleHeld(s, role) {
    if (!s.idleHandled)
        return null;
    return s.idleTime(role) || (s.idleRead ? "not shown" : "");
}

function modeChange(key, value) {
    switch (key) {
        case "dnd":
            return { icon: "do_not_disturb_on", text: "Quiet" };
        case "dndAlarms":
            return { icon: "alarm", text: "Alarms ring" };
        case "notifPopups":
            return { icon: "stacks", text: `${value} at once` };
        case "profile":
            return { icon: "bolt", text: value === "fast" ? "Fast power" : sentence(String(value)) };
        case "stream":
            return { icon: "visibility_off", text: "Streamer mode" };
        case "warmth":
            return { icon: "nightlight", text: `Night light ${value}%` };
        case "level":
            return { icon: "brightness_medium", text: `Brightness ${value}%` };
    }
    return { icon: "tune", text: labelOf(ROW_BY_KEY[key]) };
}

function repoNames(text) {
    return String(text ?? "").split(/[\s,]+/).filter(Boolean);
}

function isRepo(name) {
    return /^[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/.test(name);
}

function placeOffer(s) {
    if (s.weatherPlaceTrouble === "")
        return null;
    const typed = String(s.v("weatherPlace") ?? "");
    if (!typed)
        return { text: "The weather service could not find your connection's location.", alarm: true, buttons: [] };
    const guess = s.weatherSuggestion;
    if (guess)
        return { text: `No place called "${typed}". Did you mean ${guess.text}?`, alarm: true, buttons: [[`Use ${guess.text}`, guess.text]] };
    return { text: `No place called "${typed}". Fix the spelling, or:`, alarm: true, buttons: [["Use my connection's location", ""]] };
}

function walk(rows, page, group, parent, out) {
    for (const r of rows) {
        r.page = page.id;
        r.group = group;
        r.parent = parent;
        r.uid = `${page.id}.${out.length}`;
        out.push(r);
        if (r.k && !ROW_BY_KEY[r.k])
            ROW_BY_KEY[r.k] = r;
        if (r.layer)
            walk(r.layer, page, group, r, out);
    }
}

for (const c of CATS) {
    c.pages = c.subs.map(id => PAGES_SOURCE[id]);
    for (const p of c.pages) {
        PAGES.push(p);
        PAGE_BY_ID[p.id] = p;
        for (const g of p.groups)
            walk(g.rows, p, g, null, ROWS);
    }
}

for (const g of PAGE_BY_ID.battery.groups)
    for (const r of g.rows) {
        const own = r.dis;
        r.dis = st => !st.hasBattery || !!(own && own(st));
    }

const CAT_BY_ID = Object.create(null);
for (const c of CATS)
    CAT_BY_ID[c.id] = c;

function val(x, s) {
    return typeof x === "function" ? x(s) : x;
}

function pair(x) {
    return x !== null && typeof x === "object" && typeof x.length === "number";
}

const FACTUAL = ["alerts", "hotspot", "fontBase", "capHours", "zone", "lang", "region", "aiModel", "lowAction", "lidBattery", "padSpeed", "profile", "chargeLimit"];

function sentence(text) {
    return /^[a-z][a-z-]*(?=$|[\s,:]|\.(\s|$))/.test(text) ? text[0].toUpperCase() + text.slice(1) : text;
}

function cased(row, text) {
    return typeof row.o !== "function" || row.k === "profile" ? sentence(text) : text;
}

function options(row, s) {
    const list = val(row.o, s) || [];
    const out = [];
    for (let i = 0; i < list.length; i++) {
        const x = list[i];
        const at = pair(x) ? x : [x, x];
        out.push([at[0], typeof at[1] === "string" ? cased(row, at[1]) : at[1]]);
    }
    return out;
}

function same(a, b) {
    return String(a) === String(b);
}

function resettable(row) {
    return !!row?.k && !!row.cfg && !row.ro && !row.k.startsWith("scr:") && row.kind !== "secret" && row.kind !== "button";
}

function changed(value, fallback) {
    if (value === undefined || fallback === undefined)
        return false;
    if (typeof value === "number" && typeof fallback === "number")
        return Math.abs(value - fallback) > 1e-6;
    if (typeof value === "object" || typeof fallback === "object")
        return JSON.stringify(value) !== JSON.stringify(fallback);
    return !same(value, fallback);
}

function optionLabel(row, s, v) {
    const hit = options(row, s).find(o => same(o[0], v));
    return hit ? hit[1] : v;
}

function format(row, v, s) {
    if (row.fmtS)
        return row.fmtS(s, v);
    if (row.fmt)
        return row.fmt(v);
    return `${v}${row.unit === undefined ? "" : row.unit}`;
}

function show(row, v, s) {
    if (row.kind === "toggle")
        return v ? "on" : "off";
    if (row.o)
        return String(optionLabel(row, s, v));
    return format(row, v, s);
}

function seeThrough(alpha) {
    return Math.round((1 - alpha) * 1000) / 1000;
}

function loggedSeeThrough(v) {
    return typeof v === "number" && v > 0.5 ? seeThrough(v) : v;
}

function filesOrders(sort) {
    const words = FILES_ORDERS[sort] ?? FILES_ORDERS.name;
    return [[false, words[0]], [true, words[1]]];
}

function labelOf(row) {
    if (typeof row.label === "string")
        return row.label;
    if (row.kind === "w")
        return WIDGET_TITLES[row.w] || "";
    return "";
}

function present(item, s) {
    return !item || typeof item.away !== "function" || !item.away(s);
}

const ALIASES = {
    network: "wifi", ethernet: "wired", hotspot: "vpn", sound: "output", audio: "output", microphone: "mic", monitors: "screens", display: "screens",
    brightness: "light", theme: "colour", font: "type", appearance: "colour", general: "windows", keybinds: "shortcuts", hotkeys: "shortcuts",
    device: "about", developer: "shell", cli: "shell", power: "powermode", idle: "lock", language: "region", tray: "sidebar"
};

function pageOf(name) {
    if (PAGE_BY_ID[name])
        return name;
    if (CAT_BY_ID[name])
        return CAT_BY_ID[name].pages[0].id;
    return Object.prototype.hasOwnProperty.call(ALIASES, name) ? pageOf(ALIASES[name]) : "";
}
