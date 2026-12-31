const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "modules/island/deck-layout.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Layout = new Function(`${src}\nreturn { plan, advance, place, inside, guess, kindOf, unseenHeight };`)();

const PACE = { travel: 22, reveal: 16, snap: 24, gap: 8, still: false };

function group(key, count) {
    return { key, entries: Array.from({ length: count }, (_, i) => ({ id: `${key}${i}`, leaving: false })) };
}

function bodiesFor(rows, height) {
    return new Map(rows.map(row => [row.entry, {
        height,
        arrival: 1,
        departure: 0,
        gap: { value: row.apart ? 8 : 0, velocity: 0, target: row.apart ? 8 : 0 },
        step: { value: 0, velocity: 0, target: 0 }
    }]));
}

const view = more => Object.assign({ fanned: 1, sweeping: false, gap: 8, floor: 100000 }, more);

test("a folded group is one row that counts everything still standing", () => {
    const pile = group("a", 32);
    pile.entries[5].leaving = true;
    const plan = Layout.plan([pile, group("b", 1)], [], [], []);
    assert.deepStrictEqual(plan.rows.map(r => r.tally), [31, 1]);
});

test("an open group stands apart from its neighbours and stacks without holes", () => {
    const plan = Layout.plan([group("a", 1), group("b", 3), group("c", 1)], [], ["b"], []);
    const bodies = bodiesFor(plan.rows, 50);
    const sums = Layout.place(plan.rows, bodies, { b: { value: 1 } }, view());
    assert.deepStrictEqual(plan.rows.map(r => bodies.get(r.entry).top), [0, 50, 108, 158, 208]);
    assert.strictEqual(sums.list, 266);
    assert.strictEqual(sums.settled, 266);
});

test("a half open group shows half of what fits, its last fitting card at the edge", () => {
    const plan = Layout.plan([group("a", 32)], [], ["a"], []);
    const bodies = bodiesFor(plan.rows, 50);
    const sums = Layout.place(plan.rows, bodies, { a: { value: 0.5 } }, view({ floor: 450 }));
    assert.strictEqual(sums.list, 250);
    const seen = plan.rows.slice(1).filter(r => bodies.get(r.entry).high > 0);
    assert.deepStrictEqual(seen.map(r => r.index), [5, 6, 7, 8]);
    assert.strictEqual(bodies.get(plan.rows[8].entry).top, 200);
});

test("only the rows in view are wanted, however long the open group is", () => {
    const plan = Layout.plan([group("a", 500)], [], ["a"], []);
    const bodies = bodiesFor(plan.rows, 50);
    Layout.place(plan.rows, bodies, { a: { value: 0.1 } }, view({ floor: 800 }));
    assert.strictEqual(plan.rows.filter(r => Layout.inside(r, bodies.get(r.entry), 0, 800)).length, 16);
});

test("a dismissed card closes its room and motion comes to rest", () => {
    const pair = group("a", 1);
    const rows = Layout.plan([pair, group("b", 1)], [], [], []).rows;
    const bodies = bodiesFor(rows, 50);
    pair.entries[0].leaving = true;
    const after = Layout.plan([pair, { key: "b", entries: [rows[1].entry] }], [], [], []).rows;
    let frames = 0;
    while (Layout.advance(after, bodies, {}, rows[1].entry, PACE, 1 / 60))
        assert.ok(++frames < 200);
    assert.strictEqual(Layout.place(after, bodies, {}, view()).list, 50);
});

test("spare cards of a folded group take no room and never stand between groups", () => {
    const plan = Layout.plan([group("a", 32), group("b", 1)], [], [], [], 4);
    const bodies = bodiesFor(plan.rows, 50);
    const sums = Layout.place(plan.rows, bodies, {}, view());
    assert.strictEqual(plan.rows.filter(r => r.shut).length, 4);
    assert.strictEqual(sums.list, 100);
    assert.strictEqual(sums.settled, 100);
    assert.strictEqual(plan.rows[0].next.group.key, "b");
    assert.strictEqual(plan.rows[5].above, plan.rows[0]);
    assert.strictEqual(plan.rows.filter(r => Layout.inside(r, bodies.get(r.entry), 0, 800)).length, 2);
});

test("an unseen card is guessed from cards of its own kind first", () => {
    assert.strictEqual(Layout.guess({ body: 60, "": 40 }, "body", 10), 60);
    assert.strictEqual(Layout.guess({ body: 60, "": 40 }, "body meter", 10), 50);
    assert.strictEqual(Layout.guess({}, "body", 10), 10);
});

test("a card that was expanded out of view comes back at its collapsed height", () => {
    const body = { height: 240, collapsedHeight: 52, kind: "body" };
    assert.strictEqual(Layout.unseenHeight(body, "body", { body: 60 }, 10), 52);
    assert.strictEqual(Layout.unseenHeight(body, "body meter", { "body meter": 70 }, 10), 70);
    assert.strictEqual(Layout.unseenHeight({ collapsedHeight: 0, kind: null }, "body", { body: 60 }, 10), 60);
});
