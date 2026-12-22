const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../services/desk.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { columns, order, moveInto, standIn, fitted } = new Function(`${src}\nreturn { columns, order, moveInto, standIn, fitted };`)();

const box = (x, y, width, height) => ({ x, y, width, height });
const desk = () => ({
    clock: box(1600, 20, 300, 300),
    weather: box(1600, 340, 300, 100),
    media: box(1600, 460, 300, 60),
    system: box(20, 20, 400, 100),
    limits: box(20, 140, 320, 160)
});

const placed = (items, spots) => {
    const out = {};
    for (const key of Object.keys(items))
        out[key] = Object.assign({}, items[key], spots[key]);
    return out;
};

const clash = items => {
    const keys = Object.keys(items);
    return keys.some((a, i) => keys.slice(i + 1).some(b => {
        const p = items[a];
        const q = items[b];
        return p.x < q.x + q.width && q.x < p.x + p.width && p.y < q.y + q.height && q.y < p.y + p.height;
    }));
};

test("widgets read as columns from the left, each from the top", () => {
    assert.deepStrictEqual(columns(desk()), [["system", "limits"], ["clock", "weather", "media"]]);
    assert.deepStrictEqual(order(desk()), ["system", "limits", "clock", "weather", "media"]);
});

test("a widget moved within its column keeps the column's gaps, its top and its bottom", () => {
    const items = desk();
    const after = placed(items, moveInto(items, "media", "clock", 20));
    assert.deepStrictEqual(columns(after)[1], ["media", "clock", "weather"]);
    assert.strictEqual(after.media.y, 20);
    assert.strictEqual(after.clock.y, 100);
    assert.strictEqual(after.weather.y + after.weather.height, items.media.y + items.media.height);
    assert.ok(!clash(after));
});

test("a widget moved down lands after the one it was dropped on", () => {
    const items = desk();
    const after = placed(items, moveInto(items, "clock", "media", 20));
    assert.deepStrictEqual(columns(after)[1], ["weather", "media", "clock"]);
    assert.ok(!clash(after));
});

test("a widget moved to another column lines up with it and pushes the rest down", () => {
    const items = desk();
    const spots = moveInto(items, "limits", "weather", 20);
    const after = placed(items, spots);
    assert.deepStrictEqual(columns(after), [["system"], ["clock", "limits", "weather", "media"]]);
    assert.strictEqual(after.limits.x + after.limits.width, 1900);
    assert.ok(!spots.clock && !spots.system);
    assert.ok(!clash(after));
});

test("dropping a widget on itself or on nothing moves nothing", () => {
    assert.deepStrictEqual(moveInto(desk(), "clock", "clock", 20), {});
    assert.deepStrictEqual(moveInto(desk(), "clock", "gone", 20), {});
});

test("widgets with no place yet stand in two columns inside the screen", () => {
    const sizes = { clock: { side: "right", width: 300, height: 300 }, media: { side: "right", width: 280, height: 60 }, system: { side: "left", width: 400, height: 100 } };
    const items = standIn(["clock", "media", "system"], sizes, { width: 1920, height: 1080 }, 20);
    assert.deepStrictEqual(columns(items), [["system"], ["clock", "media"]]);
    assert.strictEqual(items.media.x + items.media.width, 1900);
    const share = fitted(items, { width: 1920, height: 1080 });
    assert.ok(Object.values(share).every(r => r.x >= 0 && r.y >= 0 && r.x + r.width <= 1 && r.y + r.height <= 1));
});
