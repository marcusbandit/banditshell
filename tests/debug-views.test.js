const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const load = (file, names) => {
    const src = fs.readFileSync(path.join(__dirname, "..", file), "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names} };`)();
};
const Hit = load("modules/panel/hitboxes.js", "walk, draw, pieces, inside, mouseKinds");
const Redraws = load("services/redraws.js", "tally, level");

const item = (x, y, width, height, extra = {}) => Object.assign({ x, y, width, height, visible: true, enabled: true, clip: false, children: [], resources: [] }, extra);

function probeFor(self) {
    const abs = (it, ax, ay) => {
        for (let p = it; p; p = p.parentItem) {
            ax += p.x;
            ay += p.y;
        }
        return { ax, ay };
    };
    return {
        self,
        kinds: obj => obj.kinds || [],
        rect: it => {
            const { ax, ay } = abs(it, 0, 0);
            return { x: ax, y: ay, width: it.width, height: it.height };
        },
        margin: h => h.margin || 0,
        zone: it => it.zone ? it.zone.map(p => ({ x: abs(it, p.x, p.y).ax, y: abs(it, p.x, p.y).ay })) : null
    };
}

function tree(root) {
    const link = it => it.children.forEach(c => {
        c.parentItem = it;
        link(c);
    });
    link(root);
    return root;
}

test("finds press, hover and handler areas and merges kinds on the same rect", () => {
    const button = item(10, 10, 40, 20, { kinds: ["press"], resources: [{ kinds: ["hover"] }, { kinds: ["hover"], enabled: false }] });
    const root = tree(item(0, 0, 200, 100, { children: [button] }));
    const found = Hit.walk(root, probeFor(null), { width: 200, height: 100 });
    assert.deepStrictEqual(found.boxes, [{ x: 10, y: 10, width: 40, height: 20, kinds: ["press", "hover"] }]);
});

test("skips hidden and disabled subtrees, the overlay itself, and what a clip cuts off", () => {
    const overlay = item(0, 0, 200, 100, { children: [item(0, 0, 10, 10, { kinds: ["press"] })] });
    const hidden = item(0, 0, 50, 50, { visible: false, children: [item(0, 0, 10, 10, { kinds: ["press"] })] });
    const off = item(0, 0, 50, 50, { enabled: false, children: [item(0, 0, 10, 10, { kinds: ["press"] })] });
    const clipped = item(100, 0, 20, 20, { clip: true, children: [item(10, 10, 30, 30, { kinds: ["drag"] }), item(40, 40, 5, 5, { kinds: ["press"] })] });
    const root = tree(item(0, 0, 200, 100, { children: [overlay, hidden, off, clipped] }));
    const found = Hit.walk(root, probeFor(overlay), { width: 200, height: 100 });
    assert.deepStrictEqual(found.boxes, [{ x: 110, y: 10, width: 10, height: 10, kinds: ["drag"] }]);
});

test("a handler's margin grows its area and zones come back in window coordinates", () => {
    const sheet = item(20, 20, 50, 50, { resources: [{ kinds: ["press"], margin: 4 }], zone: [{ x: 0, y: 0 }, { x: 10, y: 0 }, { x: 0, y: 10 }] });
    const root = tree(item(0, 0, 200, 100, { children: [sheet] }));
    const found = Hit.walk(root, probeFor(null), { width: 200, height: 100 });
    assert.deepStrictEqual(found.boxes[0], { x: 16, y: 16, width: 58, height: 58, kinds: ["press"] });
    assert.deepStrictEqual(found.zones, [[{ x: 20, y: 20 }, { x: 30, y: 20 }, { x: 20, y: 30 }]]);
});

test("a window mask cuts boxes the way Quickshell combines regions", () => {
    const frame = { rect: { x: 0, y: 0, width: 100, height: 100 }, op: "combine", regions: [
        { rect: { x: 20, y: 20, width: 60, height: 60 }, op: "subtract", regions: [] },
        { rect: { x: 40, y: 40, width: 10, height: 10 }, op: "combine", regions: [] }
    ] };
    assert.strictEqual(Hit.inside(frame, 5, 5), true);
    assert.strictEqual(Hit.inside(frame, 30, 30), false);
    assert.strictEqual(Hit.inside(frame, 45, 45), true);
    const cut = Hit.pieces({ x: 0, y: 30, width: 100, height: 20 }, frame);
    const area = cut.reduce((sum, r) => sum + r.width * r.height, 0);
    assert.strictEqual(area, 100 * 20 - 60 * 20 + 10 * 10);
    assert.deepStrictEqual(Hit.pieces({ x: 1, y: 2, width: 3, height: 4 }, null), [{ x: 1, y: 2, width: 3, height: 4 }]);
    assert.deepStrictEqual(Hit.pieces({ x: 0, y: 0, width: 10, height: 10 }, { rect: { x: 0, y: 0, width: 0, height: 0 }, op: "combine", regions: [] }), []);
});

test("a mouse area is a press, hover or drag area by its settings", () => {
    assert.deepStrictEqual(Hit.mouseKinds(true, true, false), ["press", "hover"]);
    assert.deepStrictEqual(Hit.mouseKinds(false, false, true), ["drag", "wheel"]);
    assert.deepStrictEqual(Hit.mouseKinds(false, true, false), ["hover", "wheel"]);
});

test("redraw rates leave out the overlay's own repaints and keep a short history", () => {
    let rows = Redraws.tally([], [{ key: "shell", frames: 3, own: 1, shown: true }, { key: "picker", frames: 0, own: 0, shown: false }], 3);
    assert.deepStrictEqual(rows, [{ key: "shell", rate: 2, history: [2], level: "some", worst: 0, slow: 0 }]);
    for (const frames of [60, 1, 0])
        rows = Redraws.tally(rows, [{ key: "shell", frames, own: 1, shown: true }], 3);
    assert.deepStrictEqual(rows[0].history, [59, 0, 0]);
    assert.strictEqual(Redraws.level(59), "constant");
    assert.strictEqual(rows[0].level, "idle");
});

test("redraw rows carry the worst frame gap and the count of slow frames", () => {
    const rows = Redraws.tally([], [{ key: "desktop", frames: 120, own: 0, shown: true, worst: 41.6, slow: 3 }], 3);
    assert.strictEqual(rows[0].worst, 42);
    assert.strictEqual(rows[0].slow, 3);
});

test("debug changes restarts with Qt's change view only when it is not already in that state", () => {
    const { cleanup, cli } = require("./fixtures/cli-stubs.js");
    const on = cli(["debug", "changes", "on"], { env: { BANDITSHELL_DRY: "1" } });
    assert.strictEqual(on.code, 0);
    assert.match(on.out, /restart the shell with QSG_VISUALIZE=changes/);
    const off = cli(["debug", "changes", "off"], { env: { BANDITSHELL_DRY: "1" } });
    assert.strictEqual(off.out.trim(), "changes off");
    assert.strictEqual(cli(["debug", "hitboxes", "sideways"]).code, 2);
    assert.match(cli(["debug", "redraws"], { env: { BANDITSHELL_DRY: "1" } }).out, /ipc debug redraws toggle/);
    cleanup();
});
