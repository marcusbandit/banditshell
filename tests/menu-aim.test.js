const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "components/menu-aim.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Aim = new Function(`${src}\nreturn { inZone, outline };`)();

const pane = { x: 300, y: 0, width: 400, height: 500 };
const anchor = { x: 200, y: 20 };

test("a point between the anchor and the pane's near edge is in the zone", () => {
    assert.equal(Aim.inZone({ x: 230, y: 40 }, anchor, pane, false), true);
});

test("the zone hangs like a rope: mostly down with a little inward drift stays in", () => {
    assert.equal(Aim.inZone({ x: 208, y: 70 }, anchor, pane, false), true);
});

test("straight below the anchor, or back past it, is out of the zone", () => {
    assert.equal(Aim.inZone({ x: 200, y: 60 }, anchor, pane, false), false);
    assert.equal(Aim.inZone({ x: 170, y: 40 }, anchor, pane, false), false);
});

test("below the pane's reach is out of the zone", () => {
    assert.equal(Aim.inZone({ x: 290, y: 600 }, anchor, pane, false), false);
});

test("a pane on the left takes the mirrored zone", () => {
    const left = { x: 0, y: 0, width: 150, height: 500 };
    assert.equal(Aim.inZone({ x: 170, y: 40 }, anchor, left, true), true);
    assert.equal(Aim.inZone({ x: 230, y: 40 }, anchor, left, true), false);
});

test("the outline starts at the anchor and spans the pane's near edge", () => {
    const shape = Aim.outline(anchor, pane, false, { steps: 4, slack: 0 });
    assert.deepEqual(shape[0], { x: 200, y: 20 });
    assert.deepEqual(shape[4], { x: 300, y: 0 });
    assert.deepEqual(shape[5], { x: 300, y: 500 });
});
