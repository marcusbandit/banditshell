const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const source = fs.readFileSync(path.resolve(__dirname, "../components/cover.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Cover = new Function(source + "\nreturn { placed, boxed, focusAt, spills };")();

test("a wide picture slides from its left edge to its right and never leaves a gap", () => {
    const at = x => Cover.placed(3200, 900, 1920, 1200, { x, y: 0.5 }, 1);
    assert.ok(at(0).x === 0);
    assert.strictEqual(Math.round(at(1).x + at(1).width), 1920);
    assert.ok(at(0.5).y === 0);
    assert.strictEqual(at(7).x, at(1).x);
});

test("the box stays inside the picture wherever it is dragged", () => {
    const box = Cover.boxed(3.556, 1.6, 1000, 281);
    assert.deepStrictEqual(Cover.focusAt(-50, 140, box, 1000, 281), { x: 0, y: 0.5 });
    assert.strictEqual(Cover.focusAt(2000, 140, box, 1000, 281).x, 1);
    assert.strictEqual(Cover.focusAt(500, 140, box, 1000, 281).x, 0.5);
});

test("only a picture shaped unlike the screen has an area to choose", () => {
    assert.strictEqual(Cover.spills(1.6, 1.6), false);
    assert.strictEqual(Cover.spills(3.556, 1.6), true);
    assert.strictEqual(Cover.spills(0, 1.6), false);
});
