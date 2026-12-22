const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const SETTINGS = path.join(ROOT, "modules/settings");

function lib(file, names) {
    const src = fs.readFileSync(file, "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Catalogue = lib(path.join(SETTINGS, "catalogue.js"), ["CATS", "PAGES", "PAGE_BY_ID", "CAT_BY_ID", "ROWS", "ROW_BY_KEY", "MODES", "LAYOUTS", "INDEX", "search", "hitIndexOf", "hitIsOpen", "hitToOpen", "resolve", "options", "format", "show", "step", "nearest", "labelOf", "dwindleRects", "alphabetThumbAt", "bowAt", "zoneOf", "pagesCovered", "val", "present", "nameOf", "resettable", "changed", "seeThrough", "loggedSeeThrough", "hitTitle", "hitWhy", "hitPath", "pathCuts", "marked", "pageChanges"]);
const Screens = lib(path.join(SETTINGS, "screens.js"), ["rectOf", "overlaps", "contact", "issues", "snap", "settle", "anchor", "nudge", "resize", "fit"]);
const Boards = lib(path.join(SETTINGS, "boards.js"), ["BOARDS", "SAMPLE_VIA", "kle", "extent", "rects", "board", "lit", "struck", "fromSheet"]);
const Frames = lib(path.join(SETTINGS, "scenes/keyframes.js"), ["bezier", "STANDARD", "ARRIVE", "BACK", "at", "pulse", "steps"]);

function block(file, opener) {
    const text = fs.readFileSync(file, "utf8");
    const start = text.indexOf(opener);
    assert.ok(start >= 0, `${opener} is in ${file}`);
    let i = text.indexOf("{", start);
    let depth = 0;
    for (let j = i; j < text.length; j++) {
        if (text[j] === "{")
            depth++;
        else if (text[j] === "}") {
            depth--;
            if (depth === 0)
                return text.slice(i, j + 1);
        }
    }
    throw new Error(`unclosed ${opener}`);
}

const DEFAULTS = new Function("UserFolders", `return (${block(path.join(ROOT, "config/Config.qml"), "readonly property var defaults:")});`)({ picturesAtStart: "~/Pictures" });
const STATE = path.join(SETTINGS, "SettingsState.qml");
const CONFIG_BACKED = new Function(`return (${block(STATE, "readonly property var configBacked:")});`)();
const PLAN_DEFAULTS = new Function(`return (${block(STATE, "readonly property var planDefaults:")});`)();

function lookup(values, key) {
    return key.split(".").reduce((at, part) => at === undefined || at === null ? undefined : at[part], values);
}

const NUMERIC = new Set(["neutral", "tunnelCount", "appsPlaying", "btNear", "starredCount", "trayCount", "batteryPct", "healthPct", "startupOn", "keyCount", "changeCount", "clipseWaiting", "usedMinutes"]);

function fakeState(values) {
    const all = Object.assign({}, PLAN_DEFAULTS, { mode: "none" }, values || {});
    return new Proxy({
        v: k => all[k] !== undefined ? all[k] : true,
        appsFor: () => [["firefox", "firefox"]],
        defaultName: k => k,
        defaultNote: () => "",
        kbLayouts: [{ name: "danish", code: "dk" }],
        touchpads: [{ label: "Touchpad" }],
        btConnected: ["WH-1000XM5"],
        screensOn: ["DP-1"],
        monitorNames: ["DP-1", "HDMI-A-1"],
        mirrorChoices: ["HDMI-A-1"],
        outputs: [["a", "A"]],
        inputs: [["b", "B"]],
        resolutions: [["1920x1080", "1920 × 1080"]],
        rates: [["60", "60 Hz"]],
        bandChoices: [["", "any"]],
        fonts: ["Monocraft"],
        monoFonts: ["Monocraft"],
        zoneChoices: ["Europe/Copenhagen"],
        languageChoices: [["en_GB.UTF-8", "English (UK)"]],
        formatChoices: [["da_DK.UTF-8", "Denmark"]],
        dateChoices: [["slashes", "14/10/2026"]],
        branches: ["main"],
        specialNames: [],
        pendingNote: () => ""
    }, {
        get: (target, key) => key in target ? target[key] : typeof key === "string" ? (NUMERIC.has(key) ? 3 : key === "hasBattery" || key === "healthKnown" ? true : "x") : undefined
    });
}

const EXPECTED = [
    ["connections", ["wifi", "bluetooth", "wired", "vpn"]],
    ["sound", ["output", "mic", "mixer", "notifications", "alerts"]],
    ["display", ["screens", "light"]],
    ["look", ["colour", "wallpaper", "type", "shape"]],
    ["desktop", ["sidebar", "widgets", "windows", "launcher", "clipboard"]],
    ["focus", ["modes", "clock", "screentime"]],
    ["input", ["keyboard", "shortcuts", "pointer", "tablet", "pen"]],
    ["power", ["battery", "powermode", "lock"]],
    ["apps", ["defaults", "startup", "files", "terminal", "capture"]],
    ["system", ["region", "access", "updates", "shell", "about"]]
];

test("the rail is the ten categories of the mockup, each with its pages in order", () => {
    assert.deepStrictEqual(Catalogue.CATS.map(c => [c.id, c.pages.map(p => p.id)]), EXPECTED);
});

test("every page lands in exactly one category", () => {
    const seen = Catalogue.PAGES.map(p => p.id);
    assert.strictEqual(new Set(seen).size, seen.length);
    for (const p of Catalogue.PAGES)
        assert.ok(Catalogue.CAT_BY_ID[p.cat].pages.includes(p));
});

test("every row number from the settings list 1 to 121 has a row, bar the ones the rail retired", () => {
    const covered = new Set([59, 60, 64]);
    for (const r of Catalogue.ROWS)
        for (const n of [].concat(r.n === undefined ? [] : r.n))
            covered.add(n);
    for (let n = 1; n <= 121; n++)
        assert.ok(covered.has(n), `#${n} has no row`);
});

test("every config key the panel names exists in Config defaults", () => {
    for (const r of Catalogue.ROWS)
        if (r.cfg)
            assert.notStrictEqual(lookup(DEFAULTS, r.cfg), undefined, `${r.page}/${r.k}: ${r.cfg}`);
    for (const k in CONFIG_BACKED)
        assert.notStrictEqual(lookup(DEFAULTS, CONFIG_BACKED[k]), undefined, `${k}: ${CONFIG_BACKED[k]}`);
});

test("nothing waits in the planned store: no default and no row flagged new", () => {
    assert.deepStrictEqual(PLAN_DEFAULTS, {});
    assert.ok(!/\bisNew\b/.test(fs.readFileSync(path.join(SETTINGS, "catalogue.js"), "utf8")));
});

test("rows that name a config key write that same key", () => {
    const special = new Set(["scr:bar", "wallTarget", "level", "warmth", "sheetKeyboard", "sidebar", "autoZone"]);
    for (const r of Catalogue.ROWS)
        if (r.k && r.cfg && !special.has(r.k))
            assert.strictEqual(CONFIG_BACKED[r.k], r.cfg, `${r.k} shows ${r.cfg} but writes ${CONFIG_BACKED[r.k]}`);
});

test("the island's Change place opens the row that writes weather.location", () => {
    const Forecast = lib(path.join(ROOT, "services/weather.js"), ["failureLook"]);
    const found = Catalogue.resolve(Forecast.failureLook("place").fix);
    assert.strictEqual(found.page, "clock");
    assert.strictEqual(found.row.cfg, "weather.location");
});

test("the weather rows grey out while the weather is off", () => {
    const rows = ["weatherPlace", "weatherUnits", "weatherMinutes"].map(k => Catalogue.ROW_BY_KEY[k]);
    for (const r of rows) {
        assert.strictEqual(r.dis(fakeState({ weatherShow: false })), true, r.k);
        assert.strictEqual(r.dis(fakeState({ weatherShow: true })), false, r.k);
    }
});

test("what NetworkManager owns is never written to config, and no password is stored", () => {
    for (const k of ["hotspot", "hotspotName", "hotspotPass", "hotspotBand", "vpnFirst"])
        assert.ok(!(k in CONFIG_BACKED), `${k} must not be written to config.json`);
});

test("night light, region and accessibility rows write to config", () => {
    for (const k of ["nightSched", "warmFrom", "warmTo", "clock24", "dateFormat", "reduceMotion", "largerText", "contrast"])
        assert.ok(k in CONFIG_BACKED, `${k} writes to config`);
});

test("the new config keys start where the panel's planned values did, and dates keep the shell's old look", () => {
    assert.deepStrictEqual([lookup(DEFAULTS, "screen.schedule"), lookup(DEFAULTS, "screen.warmFrom"), lookup(DEFAULTS, "screen.warmTo")], ["off", "21:00", "07:00"]);
    assert.deepStrictEqual([lookup(DEFAULTS, "region.clock24"), lookup(DEFAULTS, "region.dateFormat")], [true, "words"]);
    assert.deepStrictEqual([lookup(DEFAULTS, "access.lessMotion"), lookup(DEFAULTS, "access.largerText"), lookup(DEFAULTS, "access.moreContrast")], [false, false, false]);
    assert.strictEqual(lookup(DEFAULTS, "access.largerBase"), 11);
    assert.deepStrictEqual(lookup(DEFAULTS, "access.contrastLabel"), [0.96, 0.8, 0.68, 0.24]);
});

test("every widget and every preview has its file", () => {
    const cap = s => s.charAt(0).toUpperCase() + s.slice(1);
    for (const r of Catalogue.ROWS)
        if (r.kind === "w")
            assert.ok(fs.existsSync(path.join(SETTINGS, "widgets", `${cap(r.w)}Widget.qml`)), `widget ${r.w}`);
    for (const c of Catalogue.CATS)
        assert.ok(fs.existsSync(path.join(SETTINGS, "scenes", `${cap(c.preview)}Scene.qml`)), `scene ${c.preview}`);
    for (const p of Catalogue.PAGES)
        assert.ok(fs.existsSync(path.join(SETTINGS, "scenes", `${cap(p.preview)}Scene.qml`)), `scene ${p.preview}`);
    for (const p of Catalogue.PAGES)
        for (const g of p.groups)
            if (g.preview)
                assert.ok(fs.existsSync(path.join(SETTINGS, "scenes", `${cap(g.preview)}Scene.qml`)), `scene ${g.preview}`);
});

test("statuses, blurbs, details and options all render against a live state", () => {
    const s = fakeState();
    for (const c of Catalogue.CATS) {
        assert.strictEqual(typeof c.blurb(s), "string", c.id);
        c.suggest(s);
        for (const t of c.tiles)
            if (t.det)
                assert.strictEqual(typeof t.det(s), "string", `${c.id}/${t.k}`);
    }
    for (const p of Catalogue.PAGES)
        assert.strictEqual(typeof p.status(s), "string", p.id);
    for (const r of Catalogue.ROWS) {
        for (const f of ["state", "pending"])
            assert.strictEqual(typeof (Catalogue.val(r[f], s) ?? ""), "string", `${r.k || r.label} ${f}`);
        if (r.dis)
            r.dis(s);
        if (r.o)
            for (const o of Catalogue.options(r, s))
                assert.strictEqual(o.length, 2, `${r.k} option`);
    }
});

test("a row's line under its label only says what is true now, rows carry no explanation, and shortcuts and pending changes each have their own field", () => {
    const Lua = lib(path.join(ROOT, "services/hyprland-lua.js"), ["actionTable", "actionDescription", "scanLua", "bindAction"]);
    const actions = Lua.actionTable(fs.readFileSync(path.join(ROOT, "api/actions.tsv"), "utf8"));
    const bound = Lua.scanLua(fs.readFileSync(path.join(ROOT, "docs/hyprland-binds.example.lua"), "utf8")).binds.map(b => Lua.bindAction(b.expr, actions));
    const filesActions = Object.values(DEFAULTS.files.keys).map(String);
    for (const r of Catalogue.ROWS) {
        const name = r.k || r.label || r.w;
        assert.ok(!("detail" in r), `${name} has a detail; say state, keys or pending`);
        assert.ok(!("why" in r), `${name} explains itself under its label; put the fact in the label, a value or the state`);
        for (const f of ["state", "pending"])
            if (f in r)
                assert.strictEqual(typeof r[f], "function", `${name} ${f} is a fixed line, which explains the row; settings show no helper text`);
        if (!r.keys)
            continue;
        const [set, id] = r.keys.split(":");
        if (set === "files")
            assert.ok(filesActions.includes(id), `${name} keys ${id} is not a files action`);
        else {
            assert.strictEqual(set, "shell", `${name} keys ${r.keys}`);
            assert.ok(Lua.actionDescription(id, actions), `${name} keys ${id} is not a shell action`);
            assert.ok(bound.includes(id), `${name} keys ${id} has no bind in the example binds`);
        }
    }
});

test("option pairs survive being handed over as array-likes", () => {
    const row = { o: [{ 0: true, 1: "forward", length: 2 }, { 0: false, 1: "back", length: 2 }] };
    assert.deepStrictEqual(Catalogue.options(row, {}), [[true, "forward"], [false, "back"]]);
    assert.deepStrictEqual(Catalogue.options({ o: ["move", "swap"] }, {}), [["move", "move"], ["swap", "swap"]]);
});

test("search matches labels, keywords and config keys, and takes a list number", () => {
    assert.strictEqual(Catalogue.search("").length, 0);
    assert.strictEqual(Catalogue.search("snooze")[0].label, "Snooze");
    assert.ok(Catalogue.search("106").every(h => h.nums.includes(106)));
    assert.ok(Catalogue.search("106").length > 0);
    assert.ok(Catalogue.search("clock.cloud").some(h => h.row.cfg === "clock.cloud"));
    assert.ok(Catalogue.search("charge limit").some(h => h.page.id === "battery"));
    assert.ok(Catalogue.search("volume").length <= 12);
    assert.strictEqual(Catalogue.search("nothing like this at all").length, 0);
});

test("search joins what was typed, never two keywords across their gap", () => {
    const keys = Catalogue.search("keys").map(h => h.row.k);
    assert.ok(!keys.includes("sheetBoard") && !keys.includes("sheetKeyboard"));
    assert.ok(Catalogue.search("wifi").some(h => /wi-fi/i.test(`${h.label} ${h.row.kw || ""}`) && !/wifi/i.test(h.hay)));
    assert.ok(Catalogue.search("lock-screen").length > 0 && Catalogue.search("night-light").length > 0);
    assert.strictEqual(Catalogue.search("-").length, 0);
    assert.strictEqual(Catalogue.search("& -").length, 0);
});

test("lid rows say sleep and do nothing and still store suspend and nothing", () => {
    for (const k of ["lidBattery", "lidPlugged", "lidDocked"]) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.ok(Catalogue.options(row, {}).some(o => o[0] === "suspend" && o[1] === "sleep"), k);
        assert.strictEqual(Catalogue.show(row, "suspend", {}), "sleep", k);
        assert.ok(Catalogue.options(row, {}).some(o => o[0] === "nothing" && o[1] === "do nothing"), k);
        assert.strictEqual(Catalogue.show(row, "nothing", {}), "do nothing", k);
    }
    const s = { hasLid: true, v: k => ({ profile: "balanced", lidBattery: "suspend" })[k] };
    assert.strictEqual(Catalogue.PAGE_BY_ID.powermode.status(s), "balanced · lid sleep");
    const idle = { hasLid: true, v: k => ({ profile: "balanced", lidBattery: "nothing" })[k] };
    assert.strictEqual(Catalogue.PAGE_BY_ID.powermode.status(idle), "balanced · lid does nothing");
});

test("every row names its group by a key that stays apart from other pages' groups", () => {
    for (const r of Catalogue.ROWS)
        assert.strictEqual(r.groupKey, r.group.rows[0].uid, r.uid);
    assert.notStrictEqual(Catalogue.ROW_BY_KEY.surface.groupKey, Catalogue.ROW_BY_KEY.searchAt.groupKey);
});

test("a search hit keeps its row as the title and leads to it through a path, nearest last", () => {
    const s = fakeState();
    const step = Catalogue.search("keys").find(h => h.row.k === "volStep");
    assert.strictEqual(step.label, "Keys step by");
    assert.strictEqual(Catalogue.hitPath(step, s), "sound › output › volume");
    const mixer = Catalogue.search("volume by app")[0];
    assert.strictEqual(Catalogue.hitPath(mixer, s), "sound");
    for (const h of Catalogue.search("on"))
        assert.ok(!Catalogue.hitPath(h, s).split(" › ").includes(h.label.toLowerCase()), h.label);
});

test("a shortened search path drops whole segments from the start, never part of a word", () => {
    assert.deepStrictEqual(Catalogue.pathCuts("sound › output › volume", ""), ["sound › output › volume", "… › output › volume", "… › volume"]);
    assert.deepStrictEqual(Catalogue.pathCuts("input › shortcuts › in files", "keys"), ["input › shortcuts › in files · keys", "… › shortcuts › in files · keys", "… › in files · keys"]);
    assert.deepStrictEqual(Catalogue.pathCuts("sound", ""), ["sound"]);
});

test("a search hit names its row with the heading it sits under and marks what matched", () => {
    const s = fakeState();
    const titles = q => Catalogue.search(q).map(h => Catalogue.hitTitle(h, s));
    assert.deepStrictEqual(titles("volume").slice(0, 4), ["Volume", "Volume by app", "Volume: keys step by", "Allow volume up to 150%"]);
    assert.strictEqual(titles("snooze")[0], "Alarms: snooze");
    assert.ok(titles("ethernet").includes("Ethernet"));
    const mixer = Catalogue.search("volume by app")[0];
    assert.strictEqual(Catalogue.nameOf(mixer.page, s), Catalogue.hitTitle(mixer, s));
    assert.ok(titles("keys").includes("Shell: keys") && titles("keys").includes("In files: keys"));
    const shown = h => `${Catalogue.hitTitle(h, s)} ${Catalogue.nameOf(h.page, s).toLowerCase()}`;
    const modes = Catalogue.search("sleep").find(h => h.page.id === "modes" && h.row.w === "modes");
    assert.strictEqual(Catalogue.hitWhy(modes, "sleep", shown(modes)), "sleep");
    assert.strictEqual(Catalogue.hitWhy(modes, "modes", shown(modes)), "");
    const after = Catalogue.search("sleep").find(h => h.row.k === "idleSuspend");
    assert.strictEqual(Catalogue.hitWhy(after, "sleep", shown(after)), "");
    assert.strictEqual(Catalogue.marked("Volume: keys step by", "VOLUME step", "#f00"), '<font color="#f00">Volume</font>: keys <font color="#f00">step</font> by');
    assert.strictEqual(Catalogue.marked("a <b> & c", "b", "#f00"), 'a &lt;<font color="#f00">b</font>&gt; &amp; c');
    assert.strictEqual(Catalogue.marked("Past 100%", "", "#f00"), "Past 100%");
    assert.strictEqual(Catalogue.marked("Past 100%", "#100", "#f00"), "Past 100%");
    assert.strictEqual(Catalogue.marked("İstanbul test", "test", "#f00"), "İstanbul test");
});

test("see-through is how much shows through, and config keeps the panel alpha", () => {
    assert.strictEqual(Catalogue.seeThrough(0.88), 0.12);
    assert.strictEqual(Catalogue.seeThrough(0.12), 0.88);
    assert.strictEqual(Catalogue.seeThrough(Catalogue.seeThrough(0.73)), 0.73);
    assert.strictEqual(Catalogue.seeThrough(1), 0);
    assert.strictEqual(Catalogue.seeThrough(Catalogue.seeThrough(0.875)), 0.875);
    assert.strictEqual(Catalogue.loggedSeeThrough(0.88), 0.12);
    assert.strictEqual(Catalogue.loggedSeeThrough(0.12), 0.12);
    assert.strictEqual(Catalogue.loggedSeeThrough(0.5), 0.5);
});

test("enter on a search hit that is already open steps to the next match, shift enter to the one before", () => {
    const hits = Catalogue.search("volume");
    assert.ok(hits.length > 2);
    const [a, b] = hits;
    assert.strictEqual(Catalogue.hitToOpen(hits, 0, "", a.page.id), 0);
    assert.strictEqual(Catalogue.hitToOpen(hits, 0, a.row.uid, a.page.id), 1);
    assert.strictEqual(Catalogue.hitToOpen(hits, 0, a.row.uid, "nowhere"), 0);
    assert.strictEqual(Catalogue.hitToOpen(hits, 1, a.row.uid, b.page.id), 1);
    assert.strictEqual(Catalogue.hitToOpen(hits, hits.length - 1, hits[hits.length - 1].row.uid, hits[hits.length - 1].page.id), 0);
    assert.strictEqual(Catalogue.hitToOpen([a], 0, a.row.uid, a.page.id), 0);
    assert.strictEqual(Catalogue.hitToOpen(hits, 1, b.row.uid, b.page.id, true), 0);
    assert.strictEqual(Catalogue.hitToOpen(hits, 0, a.row.uid, a.page.id, true), hits.length - 1);
    assert.strictEqual(Catalogue.hitToOpen(hits, 1, a.row.uid, a.page.id, true), 1);
    assert.ok(Catalogue.hitIsOpen(hits, 0, a.row.uid, a.page.id));
    assert.ok(!Catalogue.hitIsOpen(hits, 1, a.row.uid, a.page.id));
    assert.strictEqual(Catalogue.hitIndexOf(hits, b.row.uid), 1);
    assert.strictEqual(Catalogue.hitIndexOf(hits, "gone"), 0);
});

test("dark, dark apps, dark mode, light, night and theme all find the light or dark row", () => {
    for (const q of ["dark", "dark apps", "dark mode", "light mode", "appearance"])
        assert.strictEqual(Catalogue.search(q)[0]?.row.k, "scheme", q);
    for (const q of ["light", "night", "theme", "auto"])
        assert.ok(Catalogue.search(q).some(h => h.row.k === "scheme" && h.page.id === "colour"), q);
});

test("panel shade and highlight colour are found under their old names too", () => {
    for (const q of ["panel shade", "surface depth", "ramp"])
        assert.strictEqual(Catalogue.search(q)[0]?.row.k, "surface", q);
    for (const q of ["highlight colour", "accent", "accent strength"])
        assert.strictEqual(Catalogue.search(q)[0]?.row.k, "accent", q);
});

test("highlight colour keeps dim, mid and bright, and every panel shade has a word", () => {
    const row = Catalogue.ROW_BY_KEY.accent;
    assert.deepStrictEqual(Catalogue.options(row, {}).map(o => o[0]), ["dim", "mid", "bright"]);
    assert.strictEqual(Catalogue.show(row, "mid", {}), "normal");
    const shade = Catalogue.ROW_BY_KEY.surface;
    assert.deepStrictEqual([3, 8, -1, NaN].map(v => Catalogue.show(shade, v, {})), ["medium", "palest", "black", "black"]);
    assert.deepStrictEqual([0, 3, 8].map(v => Catalogue.show(shade, v, { lightShell: true })), ["white", "light", "grey"]);
});

test("resolve takes categories, pages, old names, row keys and config keys", () => {
    assert.deepStrictEqual(Catalogue.resolve("connections"), { cat: "connections", page: "", row: null });
    assert.strictEqual(Catalogue.resolve("wifi").page, "wifi");
    assert.strictEqual(Catalogue.resolve("monitors").page, "screens");
    assert.strictEqual(Catalogue.resolve("keybinds").page, "shortcuts");
    assert.strictEqual(Catalogue.resolve("snooze").row.k, "snooze");
    assert.strictEqual(Catalogue.resolve("windows.edge").page, "windows");
    assert.strictEqual(Catalogue.resolve("not a page"), null);
});

test("values read the way the rows say them", () => {
    const s = fakeState();
    const row = k => Catalogue.ROW_BY_KEY[k];
    assert.strictEqual(Catalogue.show(row("wifi"), true, s), "on");
    assert.strictEqual(Catalogue.show(row("volStep"), 0.05, s), "5%");
    assert.strictEqual(Catalogue.format(row("snooze"), 9, s), "9 min");
    assert.strictEqual(Catalogue.format(row("surfaceAlpha"), 0.12, s), "12%");
    assert.strictEqual(Catalogue.format(row("wallReveal"), 0, s), "cut");
    assert.strictEqual(Catalogue.format(row("mouseSpeed"), 0, s), "as is");
    assert.strictEqual(Catalogue.format(row("warmth"), 0, s), "off");
});

test("steps stay inside the range and off the float crumbs", () => {
    const r = Catalogue.ROW_BY_KEY.clipMax;
    assert.strictEqual(Catalogue.step(r, 2000, 1), 2000);
    assert.strictEqual(Catalogue.step(r, 50, -1), 50);
    assert.strictEqual(Catalogue.step(Catalogue.ROW_BY_KEY.iconScale, 1.1, 1), 1.15);
    assert.strictEqual(Catalogue.nearest(Catalogue.ROW_BY_KEY.wallFit, 1.27), 1.25);
    const zoomState = { filesZoomRange: [0.7, 2.5] };
    assert.strictEqual(Catalogue.step(Catalogue.ROW_BY_KEY.filesZoom, 2.5, 1, zoomState), 2.5);
    assert.strictEqual(Catalogue.nearest(Catalogue.ROW_BY_KEY.filesZoom, 0.6, zoomState), 0.7);
});

test("pages count the settings they cover and the new ones among them", () => {
    assert.deepStrictEqual(Catalogue.pagesCovered(Catalogue.PAGE_BY_ID.wifi), { settings: 7 });
});

test("sidebar rows point the replica at the part they change", () => {
    assert.strictEqual(Catalogue.zoneOf(Catalogue.ROW_BY_KEY.sbClock), "clock");
    assert.strictEqual(Catalogue.zoneOf(Catalogue.ROW_BY_KEY.persistent), "workspaces");
    assert.strictEqual(Catalogue.zoneOf(Catalogue.ROW_BY_KEY.sbGlance), "");
    assert.strictEqual(Catalogue.zoneOf(null), "");
});

test("the sidebar is the rail: no style choice and no rows for the open sidebar", () => {
    for (const k of ["sbStyle", "sidebarW", "sbClockWide", "sbClockWideSize", "sbNet", "sbBt", "sbBright"])
        assert.strictEqual(Catalogue.ROW_BY_KEY[k], undefined, k);
    assert.ok(!Catalogue.ROWS.some(r => r.w === "wsStyles"));
    assert.ok(!Catalogue.ROWS.some(r => String(r.dis ?? "").includes("sbStyle")));
    assert.strictEqual(lookup(DEFAULTS, "sidebar.style"), "rail");
});

test("the tray on the rail has its rows, and AI limits have none left in Settings", () => {
    assert.strictEqual(Catalogue.ROW_BY_KEY.trayMax.cfg, "sidebar.tray.max");
    assert.strictEqual(Catalogue.ROW_BY_KEY.tray.cfg, "sidebar.tray.enabled");
    assert.ok(!Catalogue.ROWS.some(r => String(r.cfg ?? "").startsWith("agentLimits.")));
});

test("the launcher position says when the screen moved it to fit", () => {
    const row = Catalogue.ROWS.find(r => r.k === "searchAt");
    assert.strictEqual(Catalogue.format(row, 0.4, { launcherPlaced: 0.4 }), "40% from top");
    assert.strictEqual(Catalogue.format(row, 0.4, { launcherPlaced: -1 }), "40% from top");
    assert.strictEqual(Catalogue.format(row, 0.6, { launcherPlaced: 0.31 }), "60% from top, moved up to fit");
    assert.strictEqual(Catalogue.format(row, 0, { launcherPlaced: 0.06 }), "0% from top, moved down to fit");
});

test("notifications in search is a row and stays off by default", () => {
    assert.strictEqual(Catalogue.ROW_BY_KEY.notificationsInSearch.cfg, "launcher.typing.notifications");
    assert.strictEqual(lookup(DEFAULTS, "launcher.typing.notifications"), false);
});

test("modes only change settings that exist", () => {
    for (const m of Catalogue.MODES)
        for (const k of Object.keys(m.set))
            assert.ok(Catalogue.ROW_BY_KEY[k], `${m.id} sets ${k}`);
});

test("dwindle splits the last window each time", () => {
    assert.deepStrictEqual(Catalogue.dwindleRects(1), [{ x: 0, y: 0, w: 100, h: 100 }]);
    const three = Catalogue.dwindleRects(3);
    assert.strictEqual(three.length, 3);
    assert.strictEqual(three[0].w, 49);
    assert.strictEqual(three[1].x, 51);
    assert.strictEqual(three[2].y, 51);
});

test("the alphabet thumb rests, travels the alphabet and lets go", () => {
    assert.strictEqual(Catalogue.alphabetThumbAt(0), null);
    assert.strictEqual(Catalogue.alphabetThumbAt(1000), 1);
    assert.strictEqual(Catalogue.alphabetThumbAt(6599), null);
    assert.strictEqual(Catalogue.bowAt(5, null, 34, 4.5), 0);
    assert.strictEqual(Catalogue.bowAt(5, 5, 34, 4.5), 1);
    assert.strictEqual(Catalogue.bowAt(20, 5, 34, 4.5), 0);
});

test("built-in boards parse from KLE and the ISO enter has its second rectangle", () => {
    assert.strictEqual(Boards.board("ansi").length, 61);
    const iso = Boards.board("iso");
    const enter = iso.find(k => k.label === "Enter");
    assert.strictEqual(enter.h, 2);
    assert.strictEqual(enter.w2, 1.5);
    assert.strictEqual(Boards.rects(iso).length, iso.length + 1);
    assert.deepStrictEqual(Boards.extent(Boards.board("ansi")), { cols: 15, rows: 5 });
    assert.ok(Boards.extent(Boards.board("split")).cols > 15);
});

test("bound keys light up on the board", () => {
    const keys = Boards.board("ansi");
    const lit = Boards.lit(keys, ["super v", "ctrl shift s"]);
    const on = keys.filter((k, i) => lit[i]).map(k => k.label.toLowerCase());
    assert.ok(on.includes("super") && on.includes("v") && on.includes("shift") && on.includes("s"));
});

test("the sheet shape lives in config", () => {
    assert.strictEqual(CONFIG_BACKED.sheetShape, "cheatsheet.shape");
    assert.strictEqual(lookup(DEFAULTS, "cheatsheet.shape"), "iso");
    assert.strictEqual(lookup(DEFAULTS, "cheatsheet.keymap"), "");
    const row = Catalogue.ROW_BY_KEY.sheetKeyboard;
    assert.deepStrictEqual(row.o.map(o => o[0]), ["iso", "ansi", "file"]);
    assert.deepStrictEqual(row.o.map(o => o[1]), ["ISO", "ANSI", "Custom"]);
});

test("keyframe curves start at 0, end at 1 and hold between frames", () => {
    for (const curve of [Frames.STANDARD, Frames.ARRIVE]) {
        assert.strictEqual(curve(0), 0);
        assert.strictEqual(curve(1), 1);
        assert.ok(Math.abs(curve(0.5) - 0.5) < 0.5);
    }
    assert.ok(Frames.BACK(0.7) > 1);
    const frames = [[[0, 20], { x: 0 }], [[60, 100], { x: 10 }]];
    assert.strictEqual(Frames.at(frames, 0.1).x, 0);
    assert.strictEqual(Frames.at(frames, 0.8).x, 10);
    const mid = Frames.at(frames, 0.4, x => x).x;
    assert.ok(Math.abs(mid - 5) < 1e-9);
    assert.ok(Math.abs(Frames.pulse(1.5, 0.5, 2) - 0.5) < 1e-9);
});

const DESK = [
    Screens.rectOf("DP-1", { mode: "1920x1200@59.95", position: "0x0", scale: 1, transform: 1 }),
    Screens.rectOf("HDMI-A-1", { mode: "5120x1440@143.99", position: "1200x240", scale: 1, transform: 0 })
];

test("a screen's size on the desk follows its mode, scale and turn", () => {
    assert.deepStrictEqual([DESK[0].w, DESK[0].h, DESK[0].hz], [1200, 1920, 60]);
    assert.deepStrictEqual([DESK[1].x, DESK[1].y, DESK[1].w, DESK[1].h], [1200, 240, 5120, 1440]);
    const scaled = Screens.rectOf("eDP-1", { mode: "2880x1800@120", position: "-1440x-900", scale: 2, transform: 0 });
    assert.deepStrictEqual([scaled.x, scaled.y, scaled.w, scaled.h], [-1440, -900, 1440, 900]);
    assert.deepStrictEqual(Screens.issues(DESK), { clash: [], loose: [] });
});

test("dragging snaps to edges and centres within reach, and leaves it alone outside", () => {
    const near = Screens.snap(DESK, "HDMI-A-1", 1206, 236, 20);
    assert.deepStrictEqual([near.x, near.y], [1200, 240]);
    assert.ok(near.guides.some(g => g.axis === "x" && g.at === 1200 && g.kind === "edge"));
    assert.ok(near.guides.some(g => g.axis === "y" && g.at === 960 && g.kind === "centre"));
    const far = Screens.snap(DESK, "HDMI-A-1", 1300, 600, 20);
    assert.deepStrictEqual([far.x, far.y, far.guides.length], [1300, 600, 0]);
});

test("lining up corner to corner marks the corner", () => {
    const s = Screens.snap(DESK, "HDMI-A-1", 1195, 4, 20);
    assert.deepStrictEqual([s.x, s.y], [1200, 0]);
    assert.deepStrictEqual(s.corner, { x: 1200, y: 0 });
});

test("a dropped screen that floats or overlaps settles against the nearest edge", () => {
    const over = Screens.settle(DESK, "HDMI-A-1", 600, 240, 20);
    const placed = Screens.rectOf("HDMI-A-1", { mode: "5120x1440@144", position: `${over.x}x${over.y}` });
    assert.ok(!Screens.overlaps(placed, DESK[0]));
    assert.ok(Screens.contact(placed, DESK[0]) > 0);
    const left = Screens.settle(DESK, "HDMI-A-1", -5300, 300, 20);
    assert.strictEqual(left.x, -5120);
    const kept = Screens.settle(DESK, "HDMI-A-1", 1200, 300, 20);
    assert.deepStrictEqual(kept, { x: 1200, y: 300 });
});

test("arrows nudge but never push one screen into another", () => {
    assert.strictEqual(Screens.nudge(DESK, "HDMI-A-1", -1, 0), null);
    assert.deepStrictEqual(Screens.nudge(DESK, "HDMI-A-1", 0, 10), { x: 1200, y: 250 });
    assert.deepStrictEqual(Screens.nudge(DESK, "HDMI-A-1", 1, 0), { x: 1201, y: 240 });
});

test("turning a screen keeps it centred and pushes what sat to its right", () => {
    const fresh = Screens.rectOf("DP-1", { mode: "1920x1200@60", position: "0x0", scale: 1, transform: 0 });
    assert.deepStrictEqual(Screens.resize(DESK, "DP-1", fresh), { "DP-1": { x: 0, y: 360 }, "HDMI-A-1": { x: 1920, y: 240 } });
});

test("the view fits every screen inside its padding", () => {
    const view = Screens.fit(DESK, 800, 400, 40);
    assert.ok(view.ox + 0 * view.k >= 39.9 && view.ox + 6320 * view.k <= 760.1);
    assert.ok(view.oy + 0 * view.k >= 39.9 && view.oy + 1920 * view.k <= 360.1);
});

test("a desktop without a battery or a lid hides what it can't use", () => {
    const mains = fakeState({});
    const desk = new Proxy(mains, { get: (t, k) => k === "hasBattery" || k === "hasLid" ? false : t[k] });
    const laptop = new Proxy(mains, { get: (t, k) => k === "hasBattery" || k === "hasLid" ? true : t[k] });
    const power = Catalogue.PAGE_BY_ID.powermode;
    assert.strictEqual(Catalogue.nameOf(power, desk), "Power");
    assert.strictEqual(Catalogue.nameOf(power, laptop), "Power and lid");
    assert.ok(!Catalogue.present(Catalogue.PAGE_BY_ID.battery, desk));
    assert.ok(Catalogue.present(Catalogue.PAGE_BY_ID.battery, laptop));
    assert.deepStrictEqual(power.groups.filter(g => Catalogue.present(g, desk)).map(g => g.t || ""), [""]);
    assert.strictEqual(power.status(desk), desk.v("profile"));
    assert.ok(Catalogue.CAT_BY_ID.power.tiles.filter(t => Catalogue.present(t, desk)).every(t => t.k !== "chargeLimit"));
});

test("the Hold charge tile shows no percentage while nothing is held", () => {
    const tile = Catalogue.CAT_BY_ID.power.tiles.find(t => t.k === "chargeLimit");
    const state = (trouble, helperMissing, limit = true) => new Proxy(fakeState({ chargeLimit: limit, chargeMax: 80 }), { get: (t, k) => k === "hasBattery" ? true : k === "chargeTrouble" ? trouble : k === "chargeNeedsHelper" ? helperMissing : t[k] });
    assert.strictEqual(tile.det(state("needs the helper", true)), "needs the helper");
    assert.strictEqual(tile.det(state("the firmware kept it at 100%", false)), "not holding");
    assert.strictEqual(tile.det(state("", false)), "80%");
    assert.strictEqual(tile.det(state("", false, false)), "off");
});

test("screen rows that wait for apply say so", () => {
    for (const k of ["scr:on", "scr:mirror", "scr:res", "scr:hz", "scr:scale", "scr:rot", "scr:vrr"]) {
        const r = Catalogue.ROWS.find(x => x.k === k);
        assert.strictEqual(r.pending({ pendingNote: () => "needs Apply", onlyOn: false }), "needs Apply", k);
    }
});

test("the idle rows keep minutes in config and every choice survives the trip", () => {
    const Durations = lib(path.join(SETTINGS, "durations.js"), ["minutesFromChoice", "choiceFromMinutes"]);
    const keys = { idleLock: "idle.lock", idleOff: "idle.screensOff", idleSuspend: "idle.sleep" };
    for (const [k, cfg] of Object.entries(keys)) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.strictEqual(row.cfg, cfg);
        assert.strictEqual(CONFIG_BACKED[k], cfg);
        assert.strictEqual(typeof lookup(DEFAULTS, cfg), "number");
        for (const [choice] of Catalogue.options(row, fakeState()))
            assert.strictEqual(Durations.choiceFromMinutes(Durations.minutesFromChoice(choice)), choice, `${k}: ${choice}`);
    }
});

test("screens that are off or mirrored take no room on the desk", () => {
    const off = Screens.rectOf("DP-1", { mode: "1920x1200@60", position: "600x0", disabled: true });
    const mirror = Screens.rectOf("DP-2", { mode: "1920x1080@60", position: "0x0", mirror: "HDMI-A-1" });
    const wide = Screens.rectOf("HDMI-A-1", { mode: "5120x1440@144", position: "0x0" });
    assert.deepStrictEqual([off.off, mirror.mirror, wide.off, wide.mirror], [true, "HDMI-A-1", false, ""]);
    assert.deepStrictEqual(Screens.issues([wide, off, mirror]), { clash: [], loose: [] });
    assert.deepStrictEqual(Screens.snap([wide, off], "HDMI-A-1", 590, 0, 20), { x: 590, y: 0, guides: [], corner: null });
});

test("the power rows are served by config or by the system", () => {
    const backed = { chargeLimit: "battery.holdCharge", chargeMax: "battery.holdAt", lowWarn: "battery.warnAt", lowAction: "battery.nearlyEmpty", lidBattery: "power.lid.onBattery", lidPlugged: "power.lid.pluggedIn", lidDocked: "power.lid.docked" };
    for (const [k, cfg] of Object.entries(backed)) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.strictEqual(row.cfg, cfg, k);
        assert.strictEqual(CONFIG_BACKED[k], cfg, k);
    }
    assert.deepStrictEqual([DEFAULTS.battery.holdCharge, DEFAULTS.battery.holdAt, DEFAULTS.battery.warnAt, DEFAULTS.battery.nearlyEmpty], [true, 80, 15, "nothing"]);
    assert.deepStrictEqual(DEFAULTS.idle, { lock: 0, screensOff: 0, sleep: 0 });
    assert.strictEqual(DEFAULTS.startup.runAutostart, false);
    assert.deepStrictEqual(DEFAULTS.power.lid, { onBattery: "suspend", pluggedIn: "suspend", docked: "nothing" });
    const profile = Catalogue.ROW_BY_KEY.profile;
    assert.ok(!profile.cfg);
    assert.ok(!("profile" in CONFIG_BACKED));
});

test("hibernate is greyed where the machine cannot do it", () => {
    const can = { hibernatePossible: true };
    const cannot = { hibernatePossible: false };
    for (const k of ["lidBattery", "lowAction"]) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.deepStrictEqual(Catalogue.val(row.unavailable, can), [], k);
        const off = Catalogue.val(row.unavailable, cannot);
        assert.strictEqual(off.length, 1, k);
        assert.ok(Catalogue.options(row, cannot).some(o => o[0] === off[0] && /^hibernate/.test(o[0])), k);
    }
    assert.deepStrictEqual(Catalogue.options(Catalogue.ROW_BY_KEY.lowAction, can).map(o => o[1]), ["sleep", "hibernate", "do nothing"]);
    assert.deepStrictEqual(Catalogue.options(Catalogue.ROW_BY_KEY.lowAction, can).map(o => o[0]), ["sleep", "hibernate", "nothing"]);
    const { nearlyEmptyFraction } = lib(path.join(ROOT, "services/battery.js"), ["nearlyEmptyFraction"]);
    assert.strictEqual(Catalogue.ROW_BY_KEY.lowAction.label, `Nearly empty at ${Math.round(nearlyEmptyFraction * 100)}%`);
    assert.strictEqual(Catalogue.show(Catalogue.ROW_BY_KEY.lowAction, "nothing", can), "do nothing");
});

test("the power mode row offers what the daemon offers and greys without one", () => {
    const row = Catalogue.ROW_BY_KEY.profile;
    assert.deepStrictEqual(Catalogue.options(row, { profileChoices: ["saver", "balanced"] }).map(o => o[0]), ["saver", "balanced"]);
    assert.strictEqual(row.dis({ profileChoices: [] }), true);
    assert.strictEqual(row.dis({ profileChoices: ["balanced"] }), false);
    const saver = Catalogue.CAT_BY_ID.power.tiles.find(t => t.k === "saver");
    assert.strictEqual(saver.dis({ profileChoices: [] }), true);
});

test("the command line names every mode the panel has", () => {
    const header = fs.readFileSync(path.join(ROOT, "cli/banditshell"), "utf8");
    const line = /banditshell focus mode \[([^\]]+)\]/.exec(header);
    assert.ok(line, "focus mode in the CLI's header");
    assert.deepStrictEqual(line[1].split("|").filter(w => w !== "list"), Catalogue.MODES.map(m => m.id));
});

test("rules are opaque to the schema merge and start empty", () => {
    const opaque = /readonly property var opaque: \[([^\]]*)\]/.exec(fs.readFileSync(path.join(ROOT, "config/Config.qml"), "utf8"));
    assert.ok(opaque[1].includes('"notifications.rules"'));
    assert.deepStrictEqual(lookup(DEFAULTS, "notifications.rules"), {});
});

test("quiet, rules and alert sounds are written to config", () => {
    for (const k of ["dnd", "dndUntil", "dndAlarms", "dndNightly", "rules", "alerts", "alertSet", "alertVol"]) {
        assert.ok(k in CONFIG_BACKED, `${k} is config backed`);
    }
    assert.deepStrictEqual(lookup(DEFAULTS, "sound"), { alerts: false, alertSet: "soft", alertVolume: 0.5 });
});

test("every mode setting can be written by the panel", () => {
    const served = new Set(["profile", "warmth", "level"]);
    for (const m of Catalogue.MODES)
        for (const k of Object.keys(m.set))
            assert.ok(k in CONFIG_BACKED || served.has(k), `${m.id} sets ${k}, which nothing writes`);
});

test("settings Hyprland owns are served by the state: not stored, read and written by case", () => {
    const state = fs.readFileSync(STATE, "utf8");
    for (const k of ["kbDelay", "kbRate", "mouseSpeed", "padSpeed", "naturalScroll", "tapClick", "layout"]) {
        assert.ok(!(k in CONFIG_BACKED), `${k} is stored in config.json`);
        assert.strictEqual(state.split(`case "${k}":`).length - 1, 2, `${k} should be one case in v() and one in write()`);
    }
    for (const k of ["kbDelay", "kbRate", "mouseSpeed", "padSpeed", "naturalScroll", "tapClick"])
        assert.ok(Catalogue.ROW_BY_KEY[k], `${k} has a row`);
});

test("pen buttons are shell keys that default to what the pen already does", () => {
    assert.strictEqual(CONFIG_BACKED.penBtn1, "pen.lowerButton");
    assert.strictEqual(CONFIG_BACKED.penBtn2, "pen.upperButton");
    assert.strictEqual(lookup(DEFAULTS, "pen.lowerButton"), "right click");
    assert.strictEqual(lookup(DEFAULTS, "pen.upperButton"), "middle click");
    for (const k of ["penBtn1", "penBtn2"]) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.ok(Catalogue.options(row, fakeState()).some(o => o[0] === lookup(DEFAULTS, CONFIG_BACKED[k])), `${k}'s default is one of its choices`);
    }
});

test("an arrangement always starts at 0,0, wherever it was dropped", () => {
    const wide = Screens.rectOf("HDMI-A-1", { mode: "5120x1440@144", position: "10000x-5280" });
    const tall = Screens.rectOf("DP-1", { mode: "1920x1200@60", position: "11040x-6720", transform: 1 });
    assert.deepStrictEqual(Screens.anchor([wide, tall]), { "HDMI-A-1": { x: 0, y: 1440 }, "DP-1": { x: 1040, y: 0 } });
    const home = Screens.rectOf("HDMI-A-1", { mode: "5120x1440@144", position: "0x1440" });
    const above = Screens.rectOf("DP-1", { mode: "1920x1200@60", position: "1040x0", transform: 1 });
    assert.deepStrictEqual(Screens.anchor([home, above]), {});
});

test("screens that are off or mirrored do not pull the arrangement", () => {
    const wide = Screens.rectOf("HDMI-A-1", { mode: "5120x1440@144", position: "300x200" });
    const off = Screens.rectOf("DP-1", { mode: "1920x1200@60", position: "-4000x-4000", disabled: true });
    const copy = Screens.rectOf("DP-2", { mode: "1920x1080@60", position: "-9000x0", mirror: "HDMI-A-1" });
    assert.deepStrictEqual(Screens.anchor([wide, off, copy]), { "HDMI-A-1": { x: 0, y: 0 } });
    assert.deepStrictEqual(Screens.anchor([off]), {});
});

test("the settings preview draws the sheet's own keys, the ISO enter as its two rectangles", () => {
    const keys = Boards.fromSheet([
        { id: "RTRN", cap: "Enter", syms: ["Return"], mod: 0, matrix: "", x: 13.5, y: 2.5, w: 1.5, h: 2, foot: 1.25 },
        { id: "LWIN", cap: "", syms: [], mod: 64, matrix: "", x: 1.25, y: 5.5, w: 1.25, h: 1, foot: 0 },
        { id: "SPCE", cap: "", syms: ["space"], mod: 0, matrix: "", x: 3.75, y: 5.5, w: 6.25, h: 1, foot: 0 }
    ]);
    const [leg, head] = Boards.rects(keys.slice(0, 1)).sort((a, b) => a.h - b.h).reverse();
    assert.deepStrictEqual([leg.x, leg.y, leg.w, leg.h], [13.75, 2.5, 1.25, 2]);
    assert.deepStrictEqual([head.x, head.y, head.w, head.h], [13.5, 2.5, 1.5, 1]);
    assert.strictEqual(Boards.extent(keys.slice(0, 1)).cols, 15);
    assert.strictEqual(keys[1].label, "Super");
    assert.ok(Boards.struck(keys[1], { super: true }));
    assert.strictEqual(keys[2].label, "Space");
    assert.ok(Boards.struck(keys[0], { return: true }));
});

test("a row offers its default back only when its value really differs", () => {
    assert.ok(Catalogue.changed(true, false));
    assert.ok(!Catalogue.changed(0.1 + 0.2, 0.3));
    assert.ok(!Catalogue.changed("2", 2));
    assert.ok(!Catalogue.changed(["a", "b"], ["a", "b"]));
    assert.ok(Catalogue.changed(["a"], ["a", "b"]));
    assert.ok(!Catalogue.changed(true, undefined));
});

test("a reset arrow is never offered for a password, a button, a read-only path or a screen row", () => {
    assert.ok(Catalogue.resettable({ k: "x", cfg: "a.b", kind: "toggle" }));
    assert.ok(!Catalogue.resettable({ k: "x", cfg: "a.b", kind: "secret" }));
    assert.ok(!Catalogue.resettable({ k: "x", cfg: "a.b", kind: "button" }));
    assert.ok(!Catalogue.resettable({ k: "x", cfg: "a.b", kind: "path", ro: true }));
    const screens = Object.values(Catalogue.ROWS).filter(r => r.k && r.k.startsWith("scr:"));
    assert.ok(screens.length > 0);
    assert.ok(screens.every(r => !Catalogue.resettable(r)));
});

test("a page offers to reset exactly the rows whose value differs from the default", () => {
    const keys = Catalogue.ROWS.filter(r => r.page === "terminal" && r.k).map(r => r.k);
    assert.ok(keys.length > 2);
    const state = (changedKeys) => ({ offersReset: k => changedKeys.includes(k), away: () => false });
    assert.deepStrictEqual(Catalogue.pageChanges("terminal", state([])), []);
    assert.deepStrictEqual(Catalogue.pageChanges("terminal", state([keys[0], keys[2]])), [keys[0], keys[2]]);
    assert.deepStrictEqual(Catalogue.pageChanges("terminal", state(["nowhere"])), []);
});

test("a page reset skips rows on a hidden group", () => {
    const row = Catalogue.ROWS.find(r => r.page === "terminal" && r.k);
    const all = { offersReset: () => true };
    assert.ok(Catalogue.pageChanges("terminal", all).includes(row.k));
    const hidden = row.group;
    const original = hidden.away;
    hidden.away = () => true;
    try {
        assert.ok(!Catalogue.pageChanges("terminal", all).includes(row.k));
    } finally {
        if (original === undefined)
            delete hidden.away;
        else
            hidden.away = original;
    }
});

test("a place the weather does not know gets one message under the row, with a way out", () => {
    const row = Catalogue.ROW_BY_KEY.weatherPlace;
    const state = (place, trouble, guess) => ({ v: k => k === "weatherPlace" ? place : true, weatherPlaceTrouble: trouble, weatherSuggestion: guess });
    assert.strictEqual(row.offer(state("Lyngby, Denmark", "", null)), null);
    assert.deepStrictEqual(row.offer(state("Lyngbyy", "x", { name: "Lyngby", country: "Denmark", text: "Lyngby, Denmark" })), {
        text: 'No place called "Lyngbyy". Did you mean Lyngby, Denmark?', alarm: true, buttons: [["Use Lyngby, Denmark", "Lyngby, Denmark"]]
    });
    assert.deepStrictEqual(row.offer(state("Xqzwvb", "x", null)).buttons, [["Use my connection's location", ""]]);
    assert.deepStrictEqual(row.offer(state("", "x", null)).buttons, []);
    assert.strictEqual(row.cfg, "weather.location");
});

test("idle rows another daemon times show its value, or say they cannot, and take no input", () => {
    const row = k => Catalogue.ROW_BY_KEY[k];
    const s = { idleHandled: true, idleHandler: "hypridle", idleRead: true, idleTimes: { lock: 600, screensOff: 0, sleep: 0 }, idleTime: r => ({ lock: "10 min", screensOff: "never", sleep: "never" })[r] };
    assert.deepStrictEqual(["idleLock", "idleOff", "idleSuspend"].map(k => row(k).held(s)), ["10 min", "never", "never"]);
    const unread = Object.assign({}, s, { idleTimes: null, idleTime: () => "" });
    assert.strictEqual(row("idleSuspend").held(unread), "not shown");
    assert.match(row("idleLock").group.rows[0].text(unread), /cannot read them/);
    assert.strictEqual(row("idleSuspend").held({ idleHandled: false }), null);
    const reading = Object.assign({}, unread, { idleRead: false });
    assert.deepStrictEqual([row("idleLock").held(reading), row("idleLock").group.rows[0].text(reading)], ["", "hypridle sets these times."]);
    assert.strictEqual(row("idleLock").group.rows[0].text({ idleHandled: false }), "");
});

test("home is a page of its own that the IPC and the search can reach", () => {
    assert.deepStrictEqual(Catalogue.resolve("home"), { cat: "", page: "home", row: null });
});

test("every desktop widget has a switch that greys out with the column", () => {
    const rows = Catalogue.PAGE_BY_ID.widgets.groups.flatMap(g => g.rows);
    const cards = rows.filter(r => r.cfg.startsWith("widgets.") && r.kind === "toggle" && r.k !== "widgetsOn");
    assert.deepStrictEqual(cards.map(r => r.cfg.split(".")[1]).sort(), Object.keys(lookup(DEFAULTS, "widgets")).filter(k => typeof lookup(DEFAULTS, `widgets.${k}`) === "boolean" && k !== "enabled").sort());
    for (const r of cards)
        assert.ok(r.dis({ v: k => k === "widgetsOn" ? false : true }), r.k);
});
