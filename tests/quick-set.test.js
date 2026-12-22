const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "../services/quick-set.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Quick = new Function(`${src}\nreturn { KEYS, GROUPS, full, shown, hiddenIn, flip, lastOne, moved, slots, tall, stack, near, arrange, read, write };`)();

const same = assert.deepStrictEqual;

test("the panel starts out as it always was", () => {
    same(Quick.shown(Quick.KEYS, [], []), Quick.GROUPS);
});

test("missing hardware stays out, hidden or not", () => {
    const seen = Quick.shown(Quick.KEYS, ["awake"], ["bluetooth", "brightness", "vpn"]);
    same(seen.tiles, ["network", "sound", "power"]);
    same(seen.switches, ["quiet", "microphone", "dark", "record"]);
    same(seen.levels, ["volume", "nightlight"]);
    same(Quick.hiddenIn(Quick.KEYS, ["awake", "vpn"], ["vpn"]), { tiles: [], switches: ["awake"], levels: [] });
});

test("a panel with nothing left shows everything the machine has", () => {
    same(Quick.shown(Quick.KEYS, Quick.KEYS, ["power"]).tiles, ["network", "bluetooth", "sound"]);
    const only = Quick.KEYS.filter(k => k !== "vpn");
    same(Quick.shown(Quick.KEYS, only, ["vpn"]).switches, ["quiet", "awake", "microphone", "dark", "record"]);
});

test("the last control left cannot be hidden, counting only what the machine has", () => {
    const hidden = Quick.KEYS.filter(k => k !== "dark" && k !== "vpn");
    assert.ok(!Quick.lastOne(Quick.KEYS, hidden, [], "dark"));
    assert.ok(Quick.lastOne(Quick.KEYS, hidden, ["vpn"], "dark"));
});

test("a hand edited order drops unknown and double keys and takes back what it forgot", () => {
    const order = Quick.full(["sound", "network", "sound", "fan", 4]);
    same(order.filter(k => Quick.GROUPS.tiles.includes(k)), ["sound", "power", "network", "bluetooth"]);
    same(order.slice().sort(), Quick.KEYS.slice().sort());
    same(Quick.full(undefined), Quick.KEYS);
    same(Quick.full("network"), Quick.KEYS);
});

test("moving a control keeps the hidden and missing ones where they were", () => {
    const seen = Quick.shown(Quick.KEYS, ["bluetooth"], []).tiles;
    const order = Quick.moved(Quick.KEYS, seen, "power", 0);
    same(order.slice(0, 4), ["power", "bluetooth", "network", "sound"]);
    same(order.slice(4), Quick.KEYS.slice(4));
    same(Quick.moved(Quick.KEYS, seen, "network", -1), Quick.KEYS);
    same(Quick.moved(Quick.KEYS, seen, "network", 9).slice(0, 4), ["sound", "bluetooth", "power", "network"]);
    same(Quick.moved(Quick.KEYS, seen, "fan", 0), Quick.KEYS);
});

test("an odd last control fills its row", () => {
    const places = Quick.slots(["a", "b", "c"], 2, 208, 60, 8, 8);
    same(places.a, { x: 0, y: 0, width: 100 });
    same(places.b, { x: 108, y: 0, width: 100 });
    same(places.c, { x: 0, y: 68, width: 208 });
    assert.strictEqual(Quick.slots(["a"], 2, 208, 60, 8, 8).a.width, 208);
    assert.strictEqual(Quick.tall(3, 2, 60, 8), 128);
    assert.strictEqual(Quick.tall(0, 2, 60, 8), 0);
});

test("an empty group takes no room and leaves no gap", () => {
    same(Quick.stack([100, 0, 50], 10), { tops: [0, 110, 110], total: 160 });
    same(Quick.stack([0, 40], 10), { tops: [0, 0], total: 40 });
    same(Quick.stack([0, 0], 10).total, 0);
});

test("a dragged control lands in the place it is over", () => {
    const list = ["a", "b", "c"];
    const places = Quick.slots(list, 2, 208, 60, 8, 8);
    assert.strictEqual(Quick.near(list, places, 60, 30, 10), 0);
    assert.strictEqual(Quick.near(list, places, 60, 190, 20), 1);
    assert.strictEqual(Quick.near(list, places, 60, 100, 200), 2);
});

test("the arc keeps its own order until the owner changes one", () => {
    const items = ["dark", "awake", "more"].map(key => ({ key }));
    const keys = list => list.map(i => i.key);
    same(keys(Quick.arrange(items, Quick.KEYS, [])), ["dark", "awake", "more"]);
    same(keys(Quick.arrange(items, Quick.KEYS, ["dark"])), ["awake", "more"]);
    const order = Quick.moved(Quick.KEYS, Quick.GROUPS.switches, "vpn", 0);
    same(keys(Quick.arrange(items, order, [])), ["dark", "awake", "more"]);
    const darkLast = Quick.moved(Quick.KEYS, Quick.GROUPS.switches, "awake", 5);
    same(keys(Quick.arrange(items, darkLast, [])), ["dark", "awake", "more"]);
    const levels = [{ key: "warmth", control: "nightlight" }, { key: "volume" }];
    same(keys(Quick.arrange(levels, Quick.KEYS, [])), ["warmth", "volume"]);
    same(keys(Quick.arrange(levels, Quick.KEYS, ["nightlight"])), ["volume"]);
    const tiles = [{ key: "network" }, { key: "sound" }, { key: "quiet" }, { key: "more" }];
    same(keys(Quick.arrange(tiles, Quick.moved(Quick.KEYS, Quick.GROUPS.tiles, "sound", 0), [])), ["sound", "network", "quiet", "more"]);
});

test("the settings write what they read", () => {
    same(Quick.write(Quick.read(["vpn", "quiet"])), ["vpn", "quiet"]);
    same(Quick.write(""), []);
    same(Quick.write("quiet  fan"), ["quiet"]);
    same(Quick.flip(["vpn"], "quiet"), ["quiet", "vpn"]);
    same(Quick.flip(["quiet", "vpn"], "quiet"), ["vpn"]);
});
