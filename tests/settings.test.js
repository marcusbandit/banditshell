const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const SETTINGS = path.join(ROOT, "modules/settings");

function lib(file, names, deps) {
    const src = fs.readFileSync(file, "utf8").replace(/^\.(pragma|import) .*$/mg, "");
    const given = deps || {};
    return new Function(...Object.keys(given), `${src}\nreturn { ${names.join(", ")} };`)(...Object.values(given));
}

const Catalogue = lib(path.join(SETTINGS, "catalogue.js"), ["CATS", "PAGES", "PAGE_BY_ID", "CAT_BY_ID", "ROWS", "ROW_BY_KEY", "MODES", "LAYOUTS", "pageOf", "options", "format", "show", "screensRead", "screensWritten", "labelOf", "sentence", "same", "val", "present", "resettable", "changed", "seeThrough", "loggedSeeThrough"]);
const Places = lib(path.join(SETTINGS, "places.js"), ["PLACES", "PLACE_BY_ID", "homeOf", "resolve", "refOf", "titleOf"], { Catalogue });
const Ask = lib(path.join(SETTINGS, "ask.js"), ["search", "every", "hitFor"], { Catalogue, Places });
const Asking = lib(path.join(SETTINGS, "asking.js"), ["prompt", "read"], { Catalogue, Places });
const Screens = lib(path.join(SETTINGS, "screens.js"), ["rectOf", "overlaps", "contact", "issues", "snap", "settle", "anchor", "nudge", "resize", "fit", "cleanScale", "scaleChoices"]);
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

test("every setting sits in exactly one place, and a link to it finds it again", () => {
    const seen = {};
    for (const place of Places.PLACES)
        for (const row of place.rows.concat(...place.sections.map(x => x.rows))) {
            assert.ok(row, `${place.id} names a row the catalogue has`);
            assert.ok(!seen[row.uid], `${row.k || row.label || row.w} is in ${place.id} and ${seen[row.uid]}`);
            seen[row.uid] = place.id;
        }
    for (const row of Catalogue.ROWS) {
        const name = row.k || row.label || row.w;
        if (!name || row.kind === "note")
            continue;
        const home = Places.homeOf(row);
        assert.ok(home, `${name} has a place`);
        if (row.k || row.act) {
            const found = Places.resolve(Places.refOf(row));
            assert.strictEqual(found.place, home.place.id, name);
            assert.strictEqual(Places.refOf(found.row), Places.refOf(row), name);
        }
    }
});

test("every page name the old settings knew still leads somewhere", () => {
    for (const page of Catalogue.PAGES)
        assert.ok(Places.PLACE_BY_ID[Places.resolve(page.id).place], page.id);
    for (const c of Catalogue.CATS)
        assert.ok(Places.PLACE_BY_ID[Places.resolve(c.id).place], c.id);
    for (const alias of ["network", "sound", "theme", "keybinds", "tray", "idle"])
        assert.ok(Places.PLACE_BY_ID[Places.resolve(alias).place], alias);
    assert.strictEqual(Places.resolve("home").place, "home");
    assert.strictEqual(Places.resolve("vpn").section, "VPN");
    assert.strictEqual(Places.resolve("shortcuts").place, "input");
    assert.strictEqual(Places.resolve("nonsense"), null);
});

test("asking in plain words puts the setting meant first", () => {
    const first = text => Ask.search(text, 8, () => true)[0]?.row.k;
    assert.strictEqual(first("sidebar width"), "railWidth");
    assert.strictEqual(first("change the rounding"), "rounding");
    assert.strictEqual(first("wifi"), "wifi");
    assert.deepStrictEqual(Ask.search("", 8), []);
    assert.deepStrictEqual(Ask.search("qqqzzz", 8), []);
    assert.ok(Ask.search("wifi", 8, r => r.k !== "wifi").every(h => h.row.k !== "wifi"));
});

test("a word every object carries is only a word", () => {
    for (const word of ["constructor", "toString", "valueOf"]) {
        assert.ok(Array.isArray(Ask.search(word, 5, null)));
        assert.strictEqual(Places.resolve(word), null);
    }
});

test("the screen arrangement can be found", () => {
    assert.strictEqual(Ask.search("arrangement", 5, null)[0].row.k, "scr:layout");
});

test("an assistant can only set what a row allows", () => {
    const s = fakeState({ rounding: 8, wifi: true, clock24: true, railWidth: 48 });
    const read = changes => Asking.read("Sure: " + JSON.stringify({ changes, say: "done" }), s).changes;
    assert.deepStrictEqual(read([{ key: "clock24", value: false }]), [{ key: "clock24", value: false }]);
    assert.deepStrictEqual(read([{ key: "clock24", value: "no" }]), []);
    assert.deepStrictEqual(read([{ key: "clock24", value: true }]), []);
    assert.deepStrictEqual(read([{ key: "filesSort", value: "bogus" }]), []);
    assert.deepStrictEqual(read([{ key: "sourceEdits", value: true }, { key: "__proto__", value: 1 }, { key: "cfgPath", value: "x" }, null]), []);
    const row = Catalogue.ROW_BY_KEY.railWidth;
    assert.deepStrictEqual(read([{ key: "railWidth", value: 99999 }]), [{ key: "railWidth", value: Catalogue.val(row.max, s) }]);
    assert.strictEqual(Asking.read("I cannot help", s), null);
    assert.deepStrictEqual(Asking.read('{"say":"No setting for that"}', s), { changes: [], say: "No setting for that" });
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
    const found = Places.resolve(Forecast.failureLook("place").fix);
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

test("every widget has its file", () => {
    const cap = s => s.charAt(0).toUpperCase() + s.slice(1);
    for (const r of Catalogue.ROWS)
        if (r.kind === "w")
            assert.ok(fs.existsSync(path.join(SETTINGS, "widgets", `${cap(r.w)}Widget.qml`)), `widget ${r.w}`);
});

test("details and options all render against a live state", () => {
    const s = fakeState();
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
    assert.deepStrictEqual(Catalogue.options(row, {}), [[true, "Forward"], [false, "Back"]]);
    assert.deepStrictEqual(Catalogue.options({ o: ["move", "swap"] }, {}), [["move", "Move"], ["swap", "Swap"]]);
});

test("lid rows say sleep and do nothing and still store suspend and nothing", () => {
    for (const k of ["lidBattery", "lidPlugged", "lidDocked"]) {
        const row = Catalogue.ROW_BY_KEY[k];
        assert.ok(Catalogue.options(row, {}).some(o => o[0] === "suspend" && o[1] === "Sleep"), k);
        assert.strictEqual(Catalogue.show(row, "suspend", {}), "Sleep", k);
        assert.ok(Catalogue.options(row, {}).some(o => o[0] === "nothing" && o[1] === "Do nothing"), k);
        assert.strictEqual(Catalogue.show(row, "nothing", {}), "Do nothing", k);
    }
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

test("highlight colour keeps dim, mid and bright, and every panel shade has a word", () => {
    const row = Catalogue.ROW_BY_KEY.accent;
    assert.deepStrictEqual(Catalogue.options(row, {}).map(o => o[0]), ["dim", "mid", "bright"]);
    assert.strictEqual(Catalogue.show(row, "mid", {}), "Normal");
    const shade = Catalogue.ROW_BY_KEY.surface;
    assert.deepStrictEqual([3, 8, -1, NaN].map(v => Catalogue.show(shade, v, {})), ["medium", "palest", "black", "black"]);
    assert.deepStrictEqual([0, 3, 8].map(v => Catalogue.show(shade, v, { lightShell: true })), ["white", "light", "grey"]);
});

test("values read the way the rows say them", () => {
    const s = fakeState();
    const row = k => Catalogue.ROW_BY_KEY[k];
    assert.strictEqual(Catalogue.show(row("wifi"), true, s), "on");
    assert.strictEqual(Catalogue.show(row("volStep"), 0.05, s), "5%");
    assert.strictEqual(Catalogue.format(row("snooze"), 9, s), "9 min");
    assert.strictEqual(Catalogue.format(row("surfaceAlpha"), 0.12, s), "12%");
    assert.strictEqual(Catalogue.format(row("wallReveal"), 0, s), "instant");
    assert.strictEqual(Catalogue.format(row("mouseSpeed"), 0, s), "as is");
    assert.strictEqual(Catalogue.format(row("warmth"), 0, s), "off");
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
    const having = is => new Proxy(mains, { get: (t, k) => k === "hasBattery" || k === "hasLid" ? is : t[k] });
    const shown = (key, s) => {
        const row = Catalogue.ROW_BY_KEY[key];
        return Catalogue.present(row, s) && Catalogue.present(row.group, s);
    };
    assert.ok(shown("lidBattery", having(true)));
    assert.ok(!shown("lidBattery", having(false)));
    assert.ok(Catalogue.ROW_BY_KEY.lowAction.dis(having(false)));
});

test("every scale on offer leaves whole pixels on the screen, so Hyprland keeps it", () => {
    for (const [w, h] of [[1920, 1080], [1920, 1200], [2560, 1440], [3440, 1440], [3840, 2160], [5120, 1440], [1366, 768]]) {
        const choices = Screens.scaleChoices(w, h);
        assert.ok(choices.some(c => c[0] === 1) && choices.some(c => c[0] === 2), `${w}x${h}`);
        for (const [scale] of choices) {
            const kept = Math.round(scale * 120) / 120;
            for (const side of [w / kept, h / kept])
                assert.ok(Math.abs(side - Math.round(side)) < 1e-6, `${w}x${h} at ${scale}`);
        }
    }
    assert.deepStrictEqual(Screens.scaleChoices(3840, 2160).map(c => c[1]), ["75%", "100%", "125%", "150%", "167%", "200%"]);
});

test("a scale moves to the nearest one the new resolution can hold", () => {
    assert.strictEqual(Screens.cleanScale(1920, 1080, 1.5), 1.5);
    assert.strictEqual(Screens.cleanScale(2560, 1440, 1.5), 1.6);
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
    assert.deepStrictEqual(Catalogue.options(Catalogue.ROW_BY_KEY.lowAction, can).map(o => o[1]), ["Sleep", "Hibernate", "Do nothing"]);
    assert.deepStrictEqual(Catalogue.options(Catalogue.ROW_BY_KEY.lowAction, can).map(o => o[0]), ["sleep", "hibernate", "nothing"]);
    const { nearlyEmptyFraction } = lib(path.join(ROOT, "services/battery.js"), ["nearlyEmptyFraction"]);
    assert.strictEqual(Catalogue.ROW_BY_KEY.lowAction.label, `At ${Math.round(nearlyEmptyFraction * 100)}% battery`);
    assert.strictEqual(Catalogue.show(Catalogue.ROW_BY_KEY.lowAction, "nothing", can), "Do nothing");
});

test("the power mode row offers what the daemon offers and greys without one", () => {
    const row = Catalogue.ROW_BY_KEY.profile;
    assert.deepStrictEqual(Catalogue.options(row, { profileChoices: ["saver", "balanced"] }).map(o => o[0]), ["saver", "balanced"]);
    assert.strictEqual(row.dis({ profileChoices: [] }), true);
    assert.strictEqual(row.dis({ profileChoices: ["balanced"] }), false);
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
    for (const k of ["kbDelay", "kbRate", "mouseSpeed", "padSpeed", "naturalScroll", "tapClick", "gapsIn", "borderSize", "layout"]) {
        assert.ok(!(k in CONFIG_BACKED), `${k} is stored in config.json`);
        assert.strictEqual(state.split(`case "${k}":`).length - 1, 2, `${k} should be one case in v() and one in write()`);
    }
    for (const k of ["kbDelay", "kbRate", "mouseSpeed", "padSpeed", "naturalScroll", "tapClick", "gapsIn", "borderSize"])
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

test("every desktop widget has a switch that greys out with the column", () => {
    const rows = Catalogue.PAGE_BY_ID.widgets.groups.flatMap(g => g.rows).flatMap(r => r.layer ?? [r]);
    const cards = rows.filter(r => r.cfg.startsWith("widgets.") && r.kind === "toggle" && r.k !== "widgetsOn");
    assert.deepStrictEqual(cards.map(r => r.cfg.split(".")[1]).sort(), Object.keys(lookup(DEFAULTS, "widgets")).filter(k => typeof lookup(DEFAULTS, `widgets.${k}`) === "boolean" && k !== "enabled").sort());
    for (const r of cards)
        assert.ok(r.dis({ v: k => k === "widgetsOn" ? false : true }), r.k);
});

test("screens without a sidebar read and write back unchanged", () => {
    const own = { "DP-9": false, "HDMI-A-9": true };
    assert.deepStrictEqual(Catalogue.screensWritten(Catalogue.screensRead(own)), own);
    assert.strictEqual(Catalogue.screensRead({}), "");
    assert.deepStrictEqual(Catalogue.screensWritten(""), {});
});
