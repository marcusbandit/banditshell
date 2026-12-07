const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const load = file => fs.readFileSync(path.join(ROOT, file), "utf8").replace(/^\.pragma .*$/m, "");
const Motion = new Function(load("services/lyric-motion.js") + "\nreturn { riseStep, letterWave, motions, balance, held, letterTimes, syllables, rightToLeft };")();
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

test.describe("syllable motion", () => {
    const words = [word("hello", 1, 1.4), word("there", 1.4, 1.8)];
    const split = { text: "changing", start: 1, end: 1.6, parts: [{ size: 5, start: 1, end: 1.3 }, { size: 3, start: 1.3, end: 1.6 }] };

    test.it("sung words lift in order and an unsung word stays down and small", () => {
        const m = Motion.motions(words, 1.5, 2, null, 0, true);
        assert.ok(m[0].parts[0].lift < 0);
        assert.ok(m[0].parts[0].lift <= m[1].parts[0].lift + 1e-9);
        const before = Motion.motions(words, 0.5, 2, null, 0, true);
        assert.ok(before[0].parts[0].lift === 0);
        assert.strictEqual(before[0].parts[0].scale, 0.95);
    });

    test.it("each syllable of a split word moves on its own clock", () => {
        const syl = Motion.syllables(split);
        assert.deepStrictEqual(syl.map(s => s.text), ["chang", "ing"]);
        assert.deepStrictEqual(syl.map(s => s.from), [0, 5]);
        const m = Motion.motions([split], 1.2, 2, null, 0, true)[0].parts;
        assert.ok(m[0].fill > 0 && m[1].fill === 0);
        assert.ok(m[0].lift < 0 && m[1].lift === 0);
        assert.strictEqual(m[1].scale, 0.95);
    });

    test.it("words settle back down after the line ends", () => {
        const m = Motion.motions(words, 6, 2, null, 0, true);
        assert.ok(Math.abs(m[0].parts[0].lift) < 1e-3);
        assert.strictEqual(m[0].parts[0].fill, 1);
    });

    test.it("a seek snaps the scale and a tiny step back keeps it", () => {
        const prev = [{ parts: [{ spring: { p: 0.97, v: 0.3 } }] }, { parts: [{ spring: { p: 0.97, v: 0.3 } }] }];
        assert.strictEqual(Motion.motions(words, 1.5, 2, prev, 4, true)[1].parts[0].spring.v, 0);
        assert.strictEqual(Motion.motions(words, 1.5, 2, prev, -0.01, true)[1].parts[0].spring.p, 0.97);
    });
});

test.describe("held syllables", () => {
    test.it("a syllable held a second or more splits into timed letters", () => {
        assert.ok(Motion.held({ text: "oh", start: 0, end: 1.2 }));
        assert.ok(!Motion.held({ text: "oh", start: 0, end: 0.6 }));
        assert.ok(!Motion.held({ text: "o", start: 0, end: 2 }));
        assert.ok(!Motion.held({ text: "caf\u00e9\u0301", start: 0, end: 2 }));
        const times = Motion.letterTimes({ text: "baby", start: 0, end: 2.25 }, 0.25);
        assert.strictEqual(times.length, 4);
        assert.ok(Math.abs(times[3].end - 2) < 1e-9);
    });

    test.it("guessed timings never split into letters", () => {
        const m = Motion.motions([word("love", 0, 2)], 0.5, 3, null, 0, false);
        assert.strictEqual(m[0].parts[0].letters, null);
        assert.ok(Motion.motions([word("love", 0, 2)], 0.5, 3, null, 0, true)[0].parts[0].letters);
    });

    test.it("every timed syllable's letters jump in a wave behind the highlight", () => {
        const m = Motion.motions([word("hello", 0, 0.5)], 0.25, 1, null, 0, true)[0].parts[0].letters;
        assert.strictEqual(m.length, 5);
        assert.ok(m[0].lift < 0 && m[1].lift < 0);
        assert.ok(m[4].lift === 0);
    });

    test.it("letters swell and spread out from the middle", () => {
        const wave = Motion.letterWave([10, 10, 10, 10], 0.5, 0, 2);
        assert.ok(wave.scale[0] > 1);
        assert.ok(wave.shift[0] < 0 && wave.shift[3] > 0);
    });

    test.it("right-to-left text is spotted", () => {
        assert.ok(Motion.rightToLeft("\u05e9\u05dc\u05d5\u05dd"));
        assert.ok(!Motion.rightToLeft("hello"));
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
