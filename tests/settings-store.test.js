const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../modules/settings/settings-store.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { merge, read } = new Function(`${src}\nreturn { merge, read };`)();

const store = (ui, changes) => ({ planned: {}, ui, changes });
const change = (k, t) => ({ k, t });

test("both processes keep what they changed since the last read", () => {
    const before = store({ wallTarget: "everywhere", spot: null }, [change("a", 1)]);
    const out = merge(before, store({ wallTarget: "DP-1", spot: null }, [change("b", 3), change("a", 1)]), store({ wallTarget: "everywhere", spot: { x: 1 } }, [change("c", 2), change("a", 1)]));
    assert.deepStrictEqual(out.ui, { wallTarget: "DP-1", spot: { x: 1 } });
    assert.deepStrictEqual(out.changes.map(c => c.k), ["b", "c", "a"]);
});

test("an undone change does not come back from the file", () => {
    const before = store({}, [change("b", 2), change("a", 1)]);
    assert.deepStrictEqual(merge(before, store({}, [change("a", 1)]), before).changes, [change("a", 1)]);
});

test("a change rewritten on load replaces the one in the file", () => {
    const disk = store({}, [{ k: "a", t: 1, old: 0.9 }]);
    const upgraded = { k: "a", t: 1, old: 0.8 };
    assert.deepStrictEqual(merge(disk, store({}, [change("b", 2), upgraded]), disk).changes, [change("b", 2), upgraded]);
    assert.deepStrictEqual(merge(disk, store({}, []), disk).changes, []);
});

test("a file that does not parse reads as nothing", () => {
    assert.strictEqual(read("{ nope"), null);
    assert.deepStrictEqual(read("{}"), store({}, []));
});
