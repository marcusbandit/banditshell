const assert = require("node:assert");
const path = require("node:path");
const test = require("node:test");
const fs = require("node:fs");

const ROOT = path.resolve(__dirname, "..");

function lib(file, names) {
    const src = fs.readFileSync(file, "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Themed = lib(path.join(ROOT, "modules/settings/scenes/theme-file.js"), ["themeFrom"]);
const Scenes = lib(path.join(ROOT, "modules/settings/scenes/window-scenes.js"), ["scene", "moment", "LAYOUTS"]);
const spare = { ramp: Array(11).fill("#111111"), dim: "#222222", mid: "#333333", bright: "#444444", alarm: "#555555", hues: { red: "#660000", green: "#006600", yellow: "#666600", blue: "#000066", magenta: "#660066", cyan: "#006666" } };

test("a theme's own file gives its sample the ramp, accents and hues", () => {
    const text = 'ramp_void   = "#010203"\nramp_chrome = \'#F0F0F0\'\naccent_mid = "#ABCDEF"\norange = "#FF8800"\ngreen = "#00FF00"\naccent_dim = "red"\n[app]\naccent_bright = "#999999"\n';
    const theme = Themed.themeFrom(text, { name: "moss", bright: "#777777" }, spare);
    assert.strictEqual(theme.ramp.length, 11);
    assert.deepStrictEqual([theme.ramp[0], theme.ramp[5], theme.ramp[10]], ["#010203", "#111111", "#F0F0F0"]);
    assert.deepStrictEqual([theme.name, theme.dim, theme.mid, theme.bright, theme.alarm], ["moss", "#222222", "#ABCDEF", "#777777", "#FF8800"]);
    assert.deepStrictEqual([theme.hues.green, theme.hues.red], ["#00FF00", "#660000"]);
});

test("a theme without a file still shows the colours the catalogue knows", () => {
    const theme = Themed.themeFrom("", { name: "x", dim: "#AAAAAA", mid: "", background: "#0A0A0A", foreground: "#FAFAFA" }, spare);
    assert.deepStrictEqual([theme.dim, theme.mid, theme.ramp[1], theme.ramp[9]], ["#AAAAAA", "#333333", "#0A0A0A", "#FAFAFA"]);
});

test("the drawn windows end where the setting puts them", () => {
    const end = (name, options) => {
        const plan = Scenes.scene(name, options);
        return Scenes.moment(plan, plan.length);
    };
    const swap = end("drop", { mode: "swap" }).tiles;
    const move = end("drop", { mode: "move" }).tiles;
    assert.deepStrictEqual([swap.a.x, move.a.x].map(x => x.toFixed(2)), ["0.67", "0.33"]);
    assert.strictEqual(end("send", { follow: true }).view, 1);
    assert.strictEqual(end("send", { follow: false }).view, 0);
    assert.strictEqual(Scenes.moment(Scenes.scene("slide", { slide: 0 }), 501).view, 1);
    assert.ok(Scenes.moment(Scenes.scene("slide", { slide: 250 }), 501).view < 0.1);
});

test("tiled layouts fill the screen without overlapping", () => {
    for (const name of Object.keys(Scenes.LAYOUTS).filter(l => l !== "scrolling"))
        for (const step of Scenes.LAYOUTS[name]) {
            const area = Object.values(step).reduce((sum, t) => sum + t[2] * t[3], 0);
            assert.ok(Math.abs(area - 1) < 0.001, name);
        }
});

test("picking a theme compares against the one worn, so the first theme can be picked again", () => {
    const state = fs.readFileSync(path.join(ROOT, "modules/settings/SettingsState.qml"), "utf8");
    assert.match(state, /case "theme":\s+return Themes\.activeName;/);
});
