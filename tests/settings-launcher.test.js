const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const SETTINGS = path.resolve(__dirname, "../modules/settings");

function lib(file, names) {
    const src = fs.readFileSync(path.join(SETTINGS, file), "utf8").replace(/^\.pragma .*$/mg, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Place = lib("launcher-place.js", ["box"]);
const Scenes = lib("window/pages/launcher/scenes.js", ["TABS", "KINDS", "results", "openTab", "sceneOf", "apps"]);

const DESK = { height: 1080, at: 0.4, icon: 36, row: 42, inset: 10, melt: 34, field: 38, header: 25, small: 8, normal: 12, large: 24 };

test("the launcher stays whole on the screen wherever the slider puts it", () => {
    for (const height of [600, 1080, 1440])
        for (const icon of [18, 48])
            for (const at of [0, 0.4, 1]) {
                const box = Place.box(Object.assign({}, DESK, { height, icon, at }));
                assert.ok(box.top >= box.margin, `${height} ${icon} ${at}`);
                assert.ok(box.top + box.tallest <= height - box.margin + 0.001, `${height} ${icon} ${at}`);
            }
});

test("a kind that is off gives no result, and the one just changed leads", () => {
    const kinds = ["onlineWeather", "onlineDefine"];
    assert.deepStrictEqual(Scenes.results(kinds, () => true, "onlineDefine").rows.map(r => r.key), ["onlineDefine", "onlineWeather"]);
    assert.deepStrictEqual(Scenes.results(kinds, k => k !== "onlineDefine", "onlineDefine").rows.map(r => r.key), ["onlineWeather"]);
});

test("plugin results sit first, among the rest or last", () => {
    const at = rank => Scenes.results(["onlineWeather", "onlineDefine"], () => true, "pluginRank", rank, "").rows.findIndex(r => r.key === "pluginRank");
    assert.deepStrictEqual(["first", "mixed", "last"].map(at), [0, 1, 2]);
});

test("a link into another group turns the board to it", () => {
    assert.strictEqual(Scenes.openTab({ "launcher/System": true }, "launcher", "Computer"), "System");
    assert.strictEqual(Scenes.openTab({ "launcher/System": true, "launcher/Computer": true }, "launcher", "Computer"), "System");
    assert.strictEqual(Scenes.openTab({}, "launcher", "Online"), "Online");
});

test("the apps the clipboard skips come out trimmed and once each", () => {
    assert.deepStrictEqual(Scenes.apps(" vault, , notes,vault "), ["vault", "notes"]);
});
