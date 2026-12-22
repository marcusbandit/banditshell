.pragma library
.import "catalogue.js" as Catalogue

const PARTS = [
    {
        id: "sidebar", name: "Sidebar", icon: "dock_to_right", kw: "bar rail dock",
        top: ["sidebar", "railWidth", "sbGlance", "iconMode", "persistent"],
        more: [
            { t: "Clock and date", rows: ["sbClock", "sbClockSize", "sbDate"] },
            { t: "Icons", rows: ["sbUpdate", "sbSound", "sbBatt", "specialsShown"] },
            { t: "AI limits", rows: ["agentLimitsSidebar", "agentLimitsSize", "agentLimitsClaude", "agentLimitsAntigravity", "agentLimitsCodex"] }
        ],
        eyes: { iconMode: "rail middle", persistent: "rail middle", specialsShown: "rail middle", sbUpdate: "rail bottom", sbSound: "rail bottom", sbBatt: "rail bottom", sbClock: "rail clock", sbClockSize: "rail clock", sbDate: "rail clock", sbGlance: "rail clock", agentLimitsSidebar: "rail bottom", agentLimitsSize: "rail bottom" }
    },
    {
        id: "launcher", name: "Launcher", icon: "search", kw: "search menu apps start",
        top: ["concept", "searchAt", "launcherIcon", "launcherW", "listPinned", "listRecents"],
        more: [
            { t: "Opening", rows: ["launcherScreen", "launcherEscape", "animatePreview", "halfLife"] },
            { t: "Search results", from: ["launcher", "Search results"] },
            { t: "When nothing matches", from: ["launcher", "When nothing fits"] },
            { t: "Typing", from: ["launcher", "Typing"] },
            { t: "Apps", from: ["launcher", "Apps"] },
            { t: "Aliases and hotkeys", from: ["launcher", "Aliases and hotkeys"] },
            { t: "Snippets", from: ["launcher", "Snippets"] },
            { t: "Quicklinks", from: ["launcher", "Quicklinks"] },
            { t: "Clipboard", rows: ["clip", "clipMax", "clipDays", "clipIgnore", "clipEnter", "clipText", "clipBlob", "act:importClipse"] },
            { t: "AI", from: ["launcher", "AI"] },
            { t: "Online", from: ["launcher", "Online"] },
            { t: "System controls", from: ["launcher", "System controls"] },
            { t: "Power tools", from: ["launcher", "Power tools"] },
            { t: "Developer tools", from: ["launcher", "Developer tools"] },
            { t: "Utilities", from: ["launcher", "Utilities"] },
            { t: "Plugins", from: ["launcher", "Plugins"] }
        ]
    },
    {
        id: "notifications", name: "Notifications", icon: "notifications", kw: "popups island alerts quiet",
        top: ["notifPlace", "notifTimeout", "notifPopups", "alerts", "dnd", "dndNightly"],
        more: [
            { t: "Sounds", rows: ["alertSet", "alertVol"] },
            { t: "By app", rows: ["notifHistory", "w:rules"] },
            { t: "Top island", from: ["notifications", "The island"] },
            { t: "Modes", rows: ["w:modes"] }
        ]
    },
    {
        id: "widgets", name: "Widgets", icon: "widgets", kw: "desktop cards",
        top: ["w:widgetPicker", "widgetsOn", "widgetsShown"],
        more: [
            { t: "Weather", from: ["clock", "Weather"] },
            { t: "Alarms and timers", from: ["clock", "Alarms"] },
            { t: "Other time zones", from: ["clock", "Other time zones"] },
            { t: "Calendar", from: ["clock", "Calendar"] },
            { t: "Clock helper", from: ["clock", "Ask"] },
            { t: "Editing with AI", from: ["widgets", "Edit widget"] }
        ]
    },
    {
        id: "windows", name: "Windows", icon: "web_asset", kw: "corners borders tiling",
        top: ["follow", "rounding", "power", "border", "pushBorders", "anim"],
        more: [
            { t: "Layout", rows: ["w:winLayouts"] },
            { t: "Moving windows", rows: ["edgeLift", "dropMode", "followSent", "workspaceSlide"] },
            { t: "Screen edges", rows: ["roundOuter", "fullscreenEdge", "bare", "menuW"] }
        ],
        eyes: { follow: "window corner", rounding: "window corner", power: "window corner", border: "window corner", pushBorders: "window corner", roundOuter: "window corner" }
    },
    {
        id: "wallpaper", name: "Wallpaper", icon: "image", kw: "background picture",
        top: ["w:walls", "wallTarget", "wallTransition", "wallAnim"],
        more: [
            { t: "Reveal", rows: ["wallReveal", "act:installCutout"] },
            { t: "Picture", rows: ["wallOn", "wallFit", "wallDir", "wallAudio"] }
        ]
    },
    {
        id: "arc", name: "Edge arc", icon: "line_curve", kw: "pie radial right edge",
        top: ["arcEdge", "arcSize", "arcSounds"],
        more: []
    }
];

const COMPUTER = [
    {
        id: "internet", name: "Internet", icon: "wifi", kw: "network wifi",
        top: ["w:networkManager", "wifi", "w:nets", "autoJoin", "netCheck"],
        more: [
            { t: "Wi-Fi", rows: ["keepFresh", "portalUri"] },
            { t: "Ethernet", rows: ["wired"] },
            { t: "Hotspot", rows: ["hotspot"] },
            { t: "VPN", rows: ["w:tunnels"] }
        ]
    },
    {
        id: "sound", name: "Sound", icon: "volume_up", kw: "audio speakers",
        top: ["w:volume", "output", "input", "micLevel", "overAmp"],
        more: [
            { t: "Volume by app", rows: ["w:apps"] },
            { t: "Volume keys", rows: ["volStep"] },
            { t: "Speakers and headphones", rows: ["roleSpeakers", "roleHeadphones"] },
            { t: "Dictation", from: ["mic", "Dictation"] },
            { t: "Media keys", from: ["alerts", "Media"] }
        ]
    },
    {
        id: "screens", name: "Screens", icon: "desktop_windows", kw: "monitor display",
        top: ["scr:layout", "scr:scale", "scr:res", "scr:hz", "level", "warmth", "nightSched"],
        more: [
            { t: "This screen", rows: ["scr:on", "scr:mirror", "scr:rot", "scr:vrr", "scr:ws", "scr:bar"] },
            { t: "Night light", rows: ["warmest", "warmFrom", "warmTo"] }
        ]
    },
    {
        id: "colours", name: "Colour and text", icon: "palette", kw: "theme look appearance",
        top: ["scheme", "oled", "w:themes", "fontBase", "font"],
        more: [
            { t: "Icons", rows: ["iconFont", "iconScale"] },
            { t: "Accent colour", rows: ["accent", "hues", "fromWall"] },
            { t: "Panels", rows: ["surface", "surfaceAlpha"] },
            { t: "Day and night themes", rows: ["lightTheme", "darkTheme"] },
            { t: "Make a theme", rows: ["w:themeEditor"] },
            { t: "Accessibility", from: ["access", ""] }
        ]
    },
    {
        id: "bluetooth", name: "Bluetooth", icon: "bluetooth", kw: "wireless headphones",
        top: ["bt", "w:devices", "btVisible", "btPairable"],
        more: []
    },
    {
        id: "input", name: "Keyboard and mouse", icon: "keyboard", kw: "keys pointer touchpad",
        top: ["w:kbLayouts", "kbRate", "kbDelay", "mouseSpeed", "naturalScroll"],
        more: [
            { t: "Touchpad", rows: ["padSpeed", "tapClick"] },
            { t: "Shortcuts", rows: ["w:keys:0"] },
            { t: "Shortcuts in Files", rows: ["w:keys:1"] },
            { t: "Shortcut sheet", from: ["keyboard", "Hotkey sheet"] },
            { t: "Touch screen", rows: ["touchEdges", "gestureFeel", "autoKeyboard", "docked", "boardHeight", "boardRepeat"] },
            { t: "Pen", from: ["pen", ""] }
        ]
    },
    {
        id: "power", name: "Power and lock", icon: "bolt", kw: "battery sleep",
        top: ["w:battery", "profile", "idleNote", "idleLock", "idleOff", "idleSuspend"],
        more: [
            { t: "Charging", from: ["battery", "Charging"], needs: s => s.hasBattery },
            { t: "Closing the lid", from: ["powermode", "Lid"], needs: s => s.hasLid },
            { t: "Lock screen", from: ["lock", "Lock screen"] },
            { t: "Screen time", rows: ["w:usage", "capHours", "greyCap", "breaks"] }
        ]
    },
    {
        id: "apps", name: "Apps and updates", icon: "apps", kw: "system defaults",
        top: ["w:update", "defBrowser", "defFiles", "defTerm", "clock24", "firstDay"],
        more: [
            { t: "Other default apps", rows: ["defMail", "defImages", "defVideo"] },
            { t: "Startup apps", rows: ["w:startup"] },
            { t: "Time and language", rows: ["dateFormat", "weekNumbers", "autoZone", "zone", "lang", "region"] },
            { t: "Files", from: ["files", ""] },
            { t: "Terminal in Files", from: ["terminal", ""] },
            { t: "Screenshots", from: ["capture", "Screenshots"] },
            { t: "Streaming", from: ["capture", "Streaming"] },
            { t: "Updates", rows: ["branch", "remote", "updEvery", "kernelEvery", "upgradeCmd"] },
            { t: "Desktop shell", rows: ["tabComplete", "sourceEdits", "polkitAgent", "act:reload", "act:rules", "act:reread"] },
            { t: "Recent changes", rows: ["w:recent"] },
            { t: "Backup and restore", rows: ["act:exportCfg", "act:importCfg", "cfgPath", "statePath"] },
            { t: "About", rows: ["w:changes", "w:about", "act:tour"] }
        ]
    }
];

const PLACES = PARTS.concat(COMPUTER);
const PLACE_BY_ID = Object.create(null);
const HOME_OF = {};

function rowFor(ref) {
    const at = String(ref).split(":");
    if (at[0] === "w")
        return Catalogue.ROWS.filter(r => r.kind === "w" && r.w === at[1])[Number(at[2] || 0)];
    if (at[0] === "act")
        return Catalogue.ROWS.find(r => r.act === at[1]);
    return Catalogue.ROW_BY_KEY[ref] || Catalogue.ROWS.find(r => r.name === ref);
}

function rowsOf(section) {
    if (!section.from)
        return section.rows.map(rowFor);
    const page = Catalogue.PAGE_BY_ID[section.from[0]];
    const groups = page.groups.filter(g => (g.t || "") === section.from[1]);
    return groups.reduce((all, g) => all.concat(g.rows), []);
}

function claim(place, section, rows) {
    for (const r of rows) {
        HOME_OF[r.uid] = { place, section, row: r };
        if (r.layer)
            claim(place, section, r.layer);
    }
}

for (const p of PLACES) {
    PLACE_BY_ID[p.id] = p;
    p.part = PARTS.indexOf(p) >= 0;
    p.rows = p.top.map(rowFor);
    claim(p, null, p.rows);
    p.sections = p.more.map(m => ({ title: m.t, rows: rowsOf(m), needs: m.needs || null }));
    for (const s of p.sections)
        claim(p, s, s.rows);
}

const PAGE_PLACE = Object.create(null);
for (const page of Catalogue.PAGES) {
    const counts = {};
    for (const r of Catalogue.ROWS) {
        const home = r.page === page.id ? HOME_OF[r.uid] : null;
        if (home)
            counts[home.place.id] = (counts[home.place.id] || 0) + 1;
    }
    PAGE_PLACE[page.id] = Object.keys(counts).sort((a, b) => counts[b] - counts[a])[0] || "home";
}

function sectionOfPage(placeId, pageId) {
    const place = PLACE_BY_ID[placeId];
    if (place.rows.some(r => r.page === pageId))
        return "";
    const hit = place.sections.find(s => s.rows.some(r => r.page === pageId));
    return hit ? hit.title : "";
}

function homeOf(row) {
    return (row && HOME_OF[row.uid]) || null;
}

const PROPER = ["Claude", "Gemini", "Codex", "Antigravity", "Wikipedia", "Bluetooth", "Ethernet"];

function refOf(row) {
    if (row.k)
        return PLACE_BY_ID[row.k] ? `k:${row.k}` : row.k;
    if (row.w)
        return `w:${row.w}:${Catalogue.ROWS.filter(r => r.kind === "w" && r.w === row.w).indexOf(row)}`;
    return row.act ? `act:${row.act}` : "";
}

function titleOf(row) {
    const home = homeOf(row);
    const label = Catalogue.labelOf(row);
    if (!home || !home.place.part && label !== "Turn on" || label.toLowerCase().indexOf(home.place.name.toLowerCase()) >= 0)
        return label;
    const words = /^[A-Z][a-z]*( |$)/.test(label) && PROPER.indexOf(label.split(" ")[0]) < 0 ? label.charAt(0).toLowerCase() + label.slice(1) : label;
    return `${home.place.name}: ${words}`;
}

function sectionCalled(name) {
    const want = name.toLowerCase();
    for (const p of PLACES)
        for (const s of p.sections)
            if (s.title.toLowerCase() === want)
                return { place: p.id, section: s.title, row: null };
    return null;
}

function spotOf(row, pointed) {
    const home = homeOf(row);
    return home ? { place: home.place.id, section: home.section ? home.section.title : "", row: pointed ? row : null } : null;
}

function resolve(name) {
    const key = String(name || "");
    if (!key || key === "home")
        return { place: "home", section: "", row: null };
    if (PLACE_BY_ID[key])
        return { place: key, section: "", row: null };
    const exact = Catalogue.ROW_BY_KEY[key.replace(/^k:/, "")] || /^(w|act):/.test(key) && rowFor(key) || Catalogue.ROWS.find(r => r.cfg === key);
    if (exact)
        return spotOf(exact, true);
    const widget = Catalogue.ROWS.find(r => r.w === key);
    if (widget)
        return spotOf(widget, false);
    const page = Catalogue.pageOf(key);
    return page ? { place: PAGE_PLACE[page], section: sectionOfPage(PAGE_PLACE[page], page), row: null } : sectionCalled(key);
}

function eyeOf(place, row) {
    const eyes = (place && place.eyes) || {};
    for (let r = row; r; r = r.parent)
        if (r.k && eyes[r.k])
            return eyes[r.k];
    return "";
}

function names() {
    return ["home"].concat(PLACES.map(p => p.id), Catalogue.PAGES.map(p => p.id).filter(id => !PLACE_BY_ID[id]));
}
