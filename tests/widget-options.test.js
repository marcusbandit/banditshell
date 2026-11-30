const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../services/widget-options.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Options = new Function(`${src}\nreturn { gridKey, resolve, cleanStore, withOption };`)();

const rows = [
    { kind: "toggle", key: "names", label: "Names", value: true },
    { kind: "choice", key: "align", label: "Alignment", value: "left", choices: [{ value: "left", label: "Left" }, { value: "right", label: "Right" }] },
    { kind: "separator" },
    {
        kind: "grid",
        key: "windows",
        columns: [{ key: "small", label: "Small" }, { key: "large", label: "Large" }],
        rows: [{ key: "weekly", label: "Weekly", value: { small: true, large: true } }, { key: "weekly:fable", label: "Weekly · Fable", value: { small: false, large: true } }]
    }
];

test("a widget with nothing saved gets every row's default", () => {
    assert.deepStrictEqual(Options.resolve(rows, undefined), {
        names: true,
        align: "left",
        "windows.small.weekly": true,
        "windows.large.weekly": true,
        "windows.small.weekly:fable": false,
        "windows.large.weekly:fable": true
    });
});

test("saved values win, and values of the wrong kind fall back to the default", () => {
    const got = Options.resolve(rows, { names: false, align: "middle", "windows.small.weekly:fable": true, "windows.large.weekly": "yes" });
    assert.strictEqual(got.names, false);
    assert.strictEqual(got.align, "left");
    assert.strictEqual(got["windows.small.weekly:fable"], true);
    assert.strictEqual(got["windows.large.weekly"], true);
});

test("a choice keeps a saved value only when it is one of the choices", () => {
    assert.strictEqual(Options.resolve(rows, { align: "right" }).align, "right");
});

test("grid keys read column then row", () => {
    assert.strictEqual(Options.gridKey("windows", "medium", "session"), "windows.medium.session");
});

test("cleanStore keeps plain values per widget and drops the rest", () => {
    assert.deepStrictEqual(Options.cleanStore({ limits: { names: false, n: 2, bad: { a: 1 }, nan: NaN, list: [1] }, weather: "x", clock: [] }), { limits: { names: false, n: 2 } });
    assert.deepStrictEqual(Options.cleanStore(null), {});
    assert.deepStrictEqual(Options.cleanStore([1, 2]), {});
});

test("withOption writes one value and leaves the stored object alone", () => {
    const store = { limits: { names: true }, weather: { align: "left" } };
    const next = Options.withOption(store, "limits", "provider.codex", false);
    assert.deepStrictEqual(next, { limits: { names: true, "provider.codex": false }, weather: { align: "left" } });
    assert.deepStrictEqual(store, { limits: { names: true }, weather: { align: "left" } });
    assert.deepStrictEqual(Options.withOption({}, "weather", "align", "right"), { weather: { align: "right" } });
});
