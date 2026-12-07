const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const load = file => fs.readFileSync(path.join(ROOT, file), "utf8").replace(/^\.pragma .*$/m, "");
const Motion = new Function(load("services/lyric-motion.js") + "\nreturn { riseStep, letterWave, motions, balance, held, letterTimes };")();
const { layout } = new Function(load("services/lyrics.js") + "\nreturn { layout };")();

const word = (text, start, end) => ({ text: text, start: start, end: end, parts: [{ size: text.length, start: start, end: end }] });

test.describe("rise", () => {
    test.it("starts flat, settles at full height and never runs away", () => {
        assert.strictEqual(Motion.riseStep(0), 0);
        assert.strictEqual(Motion.riseStep(-1), 0);
        assert.ok(Math.abs(Motion.riseStep(3) - 1) < 1e-3);
        for (let t = 0; t < 3; t += 0.05)
            assert.ok(Motion.riseStep(t) < 1.01);
    });
});

test.describe("word motion", () => {
    const words = [word("hello", 1, 1.4), word("there", 1.4, 1.8)];

    test.it("sung words lift in order and an unsung word stays down and small", () => {
        const m = Motion.motions(words, 1.5, 2, null, 0);
        assert.ok(m[0].lift < m[1].lift || Math.abs(m[0].lift - m[1].lift) < 1e-9);
        assert.ok(m[0].lift < 0);
        const before = Motion.motions(words, 0.5, 2, null, 0);
        assert.ok(before[0].lift === 0);
        assert.strictEqual(before[0].scale, 0.95);
    });

    test.it("words settle back down after the line ends", () => {
        const m = Motion.motions(words, 6, 2, null, 0);
        assert.ok(Math.abs(m[0].lift) < 1e-3);
        assert.strictEqual(m[0].fill, 1);
    });

    test.it("a seek snaps the scale instead of springing across the jump", () => {
        const m = Motion.motions(words, 1.5, 2, [{ spring: { p: 0.95, v: 0 } }, { spring: { p: 0.95, v: 0 } }], 4);
        assert.strictEqual(m[1].spring.v, 0);
    });
});

test.describe("held words", () => {
    test.it("a word held a second or more splits into timed letters", () => {
        assert.ok(Motion.held(word("oh", 0, 1.2)));
        assert.ok(!Motion.held(word("oh", 0, 0.6)));
        assert.ok(!Motion.held(word("o", 0, 2)));
        const times = Motion.letterTimes(word("baby", 0, 2.25));
        assert.strictEqual(times.length, 4);
        assert.ok(Math.abs(times[3].end - 2) < 1e-9);
    });

    test.it("letters swell and spread out from the middle without moving the centre", () => {
        const wave = Motion.letterWave([10, 10, 10, 10], 0.5, 0, 2);
        assert.ok(wave.scale[0] > 1);
        assert.ok(wave.shift[0] < 0 && wave.shift[3] > 0);
        assert.ok(Math.abs(wave.shift[0] + wave.shift[3]) < 2);
    });
});

test.describe("balance", () => {
    test.it("keeps the row count and evens the rows out", () => {
        const widths = [50, 50, 50, 50, 50];
        const greedy = layout(widths, 10, 240, null);
        const even = Motion.balance(layout, widths, 10, 240, null);
        assert.strictEqual(even.length, greedy.length);
        assert.deepStrictEqual(greedy.map(r => r.count), [4, 1]);
        assert.deepStrictEqual(even.map(r => r.count), [3, 2]);
    });

    test.it("leaves a single row alone", () => {
        const rows = Motion.balance(layout, [20, 20], 5, 200, null);
        assert.strictEqual(rows.length, 1);
    });
});
