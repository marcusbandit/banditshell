const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "modules/arc/arc-geometry.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Geo = new Function(`${src}\nreturn { spanFor, radians, polar, layout, sliceAt, bands, bandAt, bandValue, valueAngle, originY, holdProgress, wedgePath };`)();

const close = (a, b) => assert.ok(Math.abs(a - b) < 1e-6, `${a} is not ${b}`);

test("the span grows 34 degrees a slice between 100 and 176", () => {
    assert.deepStrictEqual([2, 3, 4, 5, 6, 9].map(n => Geo.spanFor(n, false)), [100, 100, 136, 170, 176, 176]);
    assert.strictEqual(Geo.spanFor(2, true), 176);
});

test("on the right edge, a point left of the origin is angle 0 and below it is positive", () => {
    close(Geo.polar(-100, 0, -1).phi, 0);
    assert.ok(Geo.polar(-100, 40, -1).phi > 0);
    assert.ok(Geo.polar(-100, -40, -1).phi < 0);
    close(Geo.polar(-30, 40, -1).r, 50);
});

test("a hovered slice widens and its neighbours share what is left", () => {
    const span = Geo.radians(136);
    const even = Geo.layout([1, 1, 1, 1], span);
    close(even[0].from, -span / 2);
    close(even[3].to, span / 2);
    const grown = Geo.layout([1, 1.32, 1, 1], span);
    assert.ok(grown[1].to - grown[1].from > even[1].to - even[1].from);
    close(grown[3].to, span / 2);
});

test("angles past either end pick the end slice", () => {
    const slices = Geo.layout([1, 1, 1], Geo.radians(100));
    assert.strictEqual(Geo.sliceAt(-3, slices), 0);
    assert.strictEqual(Geo.sliceAt(0, slices), 1);
    assert.strictEqual(Geo.sliceAt(3, slices), 2);
});

test("sliding up a band raises the level and the ends clamp", () => {
    const [top, bottom] = Geo.bands(2, Geo.radians(136), 4, 230);
    assert.ok(top.bottom < bottom.top);
    close(Geo.bandValue(top.bottom, top), 0);
    close(Geo.bandValue(top.top, top), 1);
    close(Geo.bandValue(top.top - 1, top), 1);
    close(Geo.bandValue(Geo.valueAngle(0.4, bottom), bottom), 0.4);
    assert.strictEqual(Geo.bandAt(bottom.top, [top, bottom]), 1);
});

test("the pie origin follows the pointer but keeps the whole pie on screen", () => {
    const span = Geo.radians(176);
    assert.strictEqual(Geo.originY(700, 0, 1440, 250, span, 52, 12), 700);
    close(Geo.originY(0, 0, 1440, 250, span, 52, 12), 52 + 250 * Math.sin(span / 2) + 12);
    close(Geo.originY(1440, 0, 1440, 250, span, 52, 12), 1440 - 250 * Math.sin(span / 2) - 12);
    assert.strictEqual(Geo.originY(10, 0, 300, 250, span, 52, 12), 150);
});

test("a hold shows nothing for the first 120 ms, then fills by the delay", () => {
    assert.strictEqual(Geo.holdProgress(100, 500, 120), 0);
    close(Geo.holdProgress(310, 500, 120), 0.5);
    assert.strictEqual(Geo.holdProgress(900, 500, 120), 1);
});

test("a wedge path closes and stays inside its outer radius", () => {
    const d = Geo.wedgePath(0, 0, -1, 70, 170, -0.5, 0.5, 4, 12);
    assert.match(d, /^M .* Z$/);
    const numbers = d.match(/-?\d+(\.\d+)?/g).map(Number);
    assert.ok(numbers.every(v => Math.abs(v) <= 171));
});
