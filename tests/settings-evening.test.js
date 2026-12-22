const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../modules/settings/window/pages/screens/evening.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { fraction, placeOf, minutesAt, endPlaceOf, dragged } = new Function(`${src}\nreturn { fraction, placeOf, minutesAt, endPlaceOf, dragged };`)();

test("a night that passes midnight is warm on both sides of it and cold by day", () => {
    assert.strictEqual(fraction(23 * 60, 1260, 420, 5), 1);
    assert.strictEqual(fraction(2 * 60, 1260, 420, 5), 1);
    assert.strictEqual(fraction(12 * 60, 1260, 420, 5), 0);
    assert.strictEqual(fraction(420, 1260, 420, 5), 0);
});

test("a long fade climbs from the start and falls to the end", () => {
    assert.strictEqual(fraction(1290, 1260, 420, 60), 0.5);
    assert.strictEqual(fraction(405, 1260, 420, 60), 0.25);
});

test("the same start and end is no night at all", () => {
    assert.strictEqual(fraction(600, 600, 600, 5), 0);
});

test("the line runs noon to noon and a drag lands on the quarter hour", () => {
    assert.strictEqual(placeOf(0), 0.5);
    assert.strictEqual(placeOf(720), 0);
    assert.strictEqual(minutesAt(0.5, 15), 0);
    assert.strictEqual(minutesAt(placeOf(1267), 15), 1260);
    assert.strictEqual(minutesAt(1, 15), 720);
});

test("a night that ends at noon ends on the right, and neither handle jumps sides", () => {
    assert.strictEqual(endPlaceOf(720), 1);
    assert.strictEqual(endPlaceOf(420), placeOf(420));
    assert.strictEqual(dragged(1, 15, true), 720);
    assert.strictEqual(dragged(0, 15, true), 735);
    assert.strictEqual(dragged(0, 15, false), 720);
    assert.strictEqual(dragged(1, 15, false), 705);
});
