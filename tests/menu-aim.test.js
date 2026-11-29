const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "components/menu-aim.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Aim = new Function(`${src}\nreturn { aiming, keep, outline };`)();

const pane = { x: 300, y: 0, width: 400, height: 500 };
const trail = (...points) => points.map(([x, y, t]) => ({ x, y, t }));

test("moving quickly right and down toward the pane counts as aiming", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [230, 40, 60]), 60, pane, false), true);
});

test("moving straight down to the next row is not aiming", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [200, 60, 60]), 60, pane, false), false);
});

test("moving slowly toward the pane is not aiming", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [203, 22, 60]), 60, pane, false), false);
});

test("moving away from the pane is not aiming", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [170, 40, 60]), 60, pane, false), false);
});

test("a pointer that stopped is no longer aiming", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [230, 40, 60]), 200, pane, false), false);
});

test("a pane on the left is aimed at by moving left", () => {
    const left = { x: 0, y: 0, width: 150, height: 500 };
    assert.equal(Aim.aiming(trail([200, 20, 0], [170, 40, 60]), 60, left, true), true);
    assert.equal(Aim.aiming(trail([200, 20, 0], [230, 40, 60]), 60, left, true), false);
});

test("keep drops samples older than the span", () => {
    assert.deepEqual(Aim.keep(trail([0, 0, 0], [1, 1, 100], [2, 2, 190]), 200, 150).map(s => s.t), [100, 190]);
});

test("moving mostly down with a little inward drift still counts, like a hanging rope", () => {
    assert.equal(Aim.aiming(trail([200, 20, 0], [208, 70, 60]), 60, pane, false), true);
});

test("the outline starts at the pointer and spans the pane's near edge", () => {
    const shape = Aim.outline({ x: 200, y: 20 }, pane, false, { steps: 4, slack: 0 });
    assert.deepEqual(shape[0], { x: 200, y: 20 });
    assert.deepEqual(shape[4], { x: 300, y: 0 });
    assert.deepEqual(shape[5], { x: 300, y: 500 });
});
