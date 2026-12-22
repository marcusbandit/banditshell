const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const CONFIG = path.join(ROOT, "config/Config.qml");

function lib(file, names) {
    const src = fs.readFileSync(file, "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

function block(opener) {
    const text = fs.readFileSync(CONFIG, "utf8");
    const open = text.indexOf("{", text.indexOf(opener));
    let depth = 0;
    for (let j = open; j < text.length; j++) {
        if (text[j] === "{")
            depth++;
        else if (text[j] === "}" && --depth === 0)
            return text.slice(open, j + 1);
    }
    throw new Error(`unclosed ${opener}`);
}

const Scheme = lib(path.join(ROOT, "config/scheme.js"), ["modeOf", "isLight", "readableAlpha", "worstContrast"]);
const Configuration = lib(path.join(ROOT, "config/configuration.js"), ["merge", "upgrade", "assign"]);
const DEFAULTS = new Function("UserFolders", `return (${block("readonly property var defaults:")});`)({ picturesAtStart: "~/Pictures" });
const OPAQUE = new Function(`return ${fs.readFileSync(CONFIG, "utf8").match(/readonly property var opaque: (\[.*\])/)[1]};`)();
const LITERALS = new Function(`return (${block("readonly property var literals:")});`)();

const loaded = saved => Configuration.merge(DEFAULTS, Configuration.upgrade(saved), "", OPAQUE, LITERALS);

test("a config.json from before light themes still opens dark, with its own colours", () => {
    const saved = { theme: "greensteel", colour: { surface: 2, accent: "bright" }, material: { surfaceAlpha: 0.8, label: [0.9, 0.6, 0.5, 0.2] } };
    const values = loaded(saved);
    assert.strictEqual(values.colour.mode, "dark");
    assert.strictEqual(Scheme.isLight(values.colour.mode, true), false);
    assert.deepStrictEqual([values.theme, values.colour.surface, values.colour.accent], ["greensteel", 2, "bright"]);
    assert.deepStrictEqual(values.material.label, [0.9, 0.6, 0.5, 0.2]);
    assert.strictEqual(Scheme.isLight(loaded({}).colour.mode, true), false);
});

test("a chosen light, dark or auto survives a reload, and anything else reads as dark", () => {
    for (const mode of ["light", "dark", "auto"]) {
        const { values } = Configuration.assign(DEFAULTS, [["colour.mode", mode]], LITERALS);
        assert.strictEqual(loaded(values).colour.mode, mode);
    }
    for (const bad of ["sepia", "", 3, null])
        assert.strictEqual(Scheme.modeOf(loaded({ colour: { mode: bad } }).colour.mode), "dark", String(bad));
});

test("auto is light only while the schedule says it is day", () => {
    assert.deepStrictEqual([true, false].map(day => Scheme.isLight("auto", day)), [true, false]);
    assert.deepStrictEqual([true, false].map(day => Scheme.isLight("light", day)), [true, true]);
    assert.deepStrictEqual([true, false].map(day => Scheme.isLight("dark", day)), [false, false]);
});

test.describe("readable surface", () => {
    const slate = [0x1d / 255, 0x21 / 255, 0x26 / 255];
    const ink = [0xee / 255, 0xf2 / 255, 0xf5 / 255];
    const labels = [0.92, 0.58, 0.45];
    const plates = [0, 0.07, 0.145];
    const kept = (alpha, label, plate) => Scheme.worstContrast(slate, ink, label, plate, alpha) / Scheme.worstContrast(slate, ink, label, plate, 1);

    test.it("raises a see-through panel until every text role on every plate keeps its contrast over white", () => {
        const floor = Scheme.readableAlpha(slate, ink, labels, plates, 0.5);
        assert.ok(floor > 0.88 && floor < 0.95, String(floor));
        for (const label of labels)
            for (const plate of plates)
                assert.ok(kept(floor, label, plate) >= 0.85 || Scheme.worstContrast(slate, ink, label, plate, floor) >= 4.5, `${label} on ${plate}`);
        assert.ok(labels.some(label => plates.some(plate => kept(floor - 0.01, label, plate) < 0.85 && Scheme.worstContrast(slate, ink, label, plate, floor - 0.01) < 4.5)));
    });

    test.it("leaves a panel that already reads, and starts the search from the chosen alpha", () => {
        assert.strictEqual(Scheme.readableAlpha(slate, ink, labels, plates, 0.97), 0.97);
        assert.strictEqual(Scheme.readableAlpha(slate, ink, labels, plates, 1), 1);
        assert.strictEqual(Scheme.readableAlpha(slate, ink, labels, plates, 0.885), Scheme.readableAlpha(slate, ink, labels, plates, 0.5));
    });

    test.it("guards a light look against black behind it", () => {
        const paper = [0.96, 0.97, 0.98];
        const dark = [0.12, 0.13, 0.15];
        const floor = Scheme.readableAlpha(paper, dark, [0.92, 0.7, 0.6], plates, 0.5);
        assert.ok(floor > 0.5 && floor < 1, String(floor));
        assert.ok(Scheme.worstContrast(paper, dark, 0.7, 0, floor) < Scheme.worstContrast(paper, dark, 0.7, 0, 1));
    });
});

test.describe("light mode", () => {
    const Light = lib(path.join(ROOT, "config/scheme.js"), ["lightRamp", "lightAccent", "toLch"]);
    const slate = ["#08090B", "#0F1114", "#181B1F", "#1D2126", "#262B31", "#3A4149", "#545D67", "#78838F", "#A5AEB8", "#D0D7DD", "#EEF2F5"];

    test.it("never reaches white: the lightest stop stays at a soft grey and the page sits below it", () => {
        const ramp = Light.lightRamp(slate);
        assert.ok(Math.max(...ramp.map(c => Light.toLch(c).l)) <= 0.961, ramp[0]);
        assert.ok(Math.abs(Light.toLch(ramp[1]).l - 0.936) < 0.01, ramp[1]);
    });

    test.it("matches the theme repo's theme-set, so the shell and the apps agree", () => {
        assert.deepStrictEqual(Light.lightRamp(slate).map(c => c.toUpperCase()), ["#F0F2F5", "#E7EAEE", "#DBDFE5", "#D3D9DF", "#C7CED6", "#AEB7C0", "#919BA6", "#6C7782", "#485059", "#2A2F34", "#181B1D"]);
    });

    test.it("puts every pastel hue at the same darker lightness with more chroma", () => {
        for (const hex of ["#F29BA8", "#85CB94", "#72C2F2", "#DAA0DD"]) {
            const dark = Light.toLch(hex);
            const light = Light.toLch(Light.lightAccent(hex));
            assert.ok(Math.abs(light.l - 0.52) < 0.01, hex);
            assert.ok(light.c > dark.c * 0.99, hex);
        }
    });

    test.it("darkens every system hue with the theme, and a theme without hues still turns light", () => {
        const Themes = lib(path.join(ROOT, "config/scheme.js"), ["lightTheme", "toLch"]);
        const theme = { name: "slate", ramp: slate, dim: "#5B8FB0", mid: "#7FB3D4", bright: "#B8DCF0", alarm: "#FF7A4D" };
        const hues = { red: "#F29BA8", green: "#85CB94", yellow: "#D1B565", blue: "#72C2F2", magenta: "#DAA0DD", cyan: "#58CDC9" };
        const light = Themes.lightTheme(Object.assign({ hues }, theme));
        assert.deepStrictEqual(Object.keys(light.hues), Object.keys(hues));
        for (const k in hues)
            assert.ok(Math.abs(Themes.toLch(light.hues[k]).l - 0.52) < 0.01, k);
        assert.deepStrictEqual(Themes.lightTheme(theme).hues, {});
    });
});

test("OLED black turns the ramp up to the panel shade pure black and leaves the rest", () => {
    const Themes = lib(path.join(ROOT, "config/scheme.js"), ["oledTheme"]);
    const theme = { name: "t", ramp: ["#08090b", "#0f1114", "#181b1f", "#1d2126", "#262b31", "#eef2f5"], mid: "#7fb3d4" };
    const oled = Themes.oledTheme(theme, 3);
    assert.deepStrictEqual(oled.ramp, ["#000000", "#000000", "#000000", "#000000", "#262b31", "#eef2f5"]);
    assert.strictEqual(oled.mid, "#7fb3d4");
    assert.strictEqual(theme.ramp[0], "#08090b");
});

test("no colour named on-something is bound where it is declared, since QML drops that binding and leaves it black", () => {
    const text = fs.readFileSync(path.join(ROOT, "config/Appearance.qml"), "utf8");
    assert.deepStrictEqual(text.match(/property color on[A-Z]\w*:.*/g) ?? [], []);
    assert.match(text, /property: "onChosen"\s+value: root\.colour\.ink/);
});
