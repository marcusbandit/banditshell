const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const PAGES = path.resolve(__dirname, "../modules/settings/window/pages");

function lib(file, names) {
    const src = fs.readFileSync(path.join(PAGES, file), "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Night = lib("notifications/night.js", ["shareOf", "minutesAt", "held", "shifted", "pieces", "inside"]);
const Shelf = lib("widgets/shelf.js", ["ordered", "picture", "KEYS"]);
const Desk = new Function(`${fs.readFileSync(path.resolve(__dirname, "../services/desk.js"), "utf8").replace(/^\.pragma .*$/m, "")}\nreturn { standIn, fitted };`)();

test("the night line runs from noon to noon in quarter hours", () => {
    assert.strictEqual(Night.shareOf(720), 0);
    assert.strictEqual(Night.shareOf(0), 0.5);
    assert.strictEqual(Night.minutesAt(0.5), 0);
    assert.strictEqual(Night.minutesAt(0.5 + 7 / 1440), 0);
    assert.strictEqual(Night.minutesAt(1), 720);
});

test("the two ends of the night never meet, since equal times hold nothing", () => {
    assert.deepStrictEqual(Night.held("from", 450, 1320, 450), { from: 435, to: 450 });
    assert.deepStrictEqual(Night.held("to", 1320, 1320, 450), { from: 1320, to: 1335 });
    assert.deepStrictEqual(Night.held("to", 1440, 1320, 450), { from: 1320, to: 0 });
});

test("sliding the night keeps its length across midnight", () => {
    assert.deepStrictEqual(Night.shifted(1320, 450, 130), { from: 15, to: 585 });
    assert.deepStrictEqual(Night.shifted(15, 585, -30), { from: 1425, to: 555 });
});

test("a night over noon is drawn as two pieces", () => {
    assert.strictEqual(Night.pieces(1320, 450).length, 1);
    assert.strictEqual(Night.pieces(660, 780).length, 2);
    assert.strictEqual(Night.pieces(1320, 720).length, 1);
    assert.ok(Night.inside(0.5, 1320, 450));
    assert.ok(!Night.inside(0.1, 1320, 450));
});

test("the picture keeps real places and puts a waiting widget below them", () => {
    const desk = { width: 1000, height: 500, gap: 10, items: { clock: { x: 700, y: 10, width: 290, height: 200 } } };
    const seen = Shelf.picture(desk, ["widgetClock", "widgetMedia"], 2, Desk.standIn, Desk.fitted);
    assert.deepStrictEqual(seen.waiting, ["media"]);
    assert.strictEqual(seen.spots.clock.x, 0.7);
    assert.ok(seen.spots.media.y >= 210 / 500);
});

test("widgets that are not on the desk keep their order after the ones that are", () => {
    const next = Shelf.ordered(Shelf.KEYS, Shelf.KEYS, ["system", "clock"]);
    assert.deepStrictEqual(next.slice(0, 3), ["widgetSystem", "widgetClock", "widgetWeather"]);
    assert.strictEqual(next.length, Shelf.KEYS.length);
});
