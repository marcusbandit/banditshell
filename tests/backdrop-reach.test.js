const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "modules/wallpaper/backdrop-reach.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { reaches, retryAfter } = new Function(src + "\nreturn { reaches, retryAfter };")();

const none = { x: 0, y: 0, width: 0, height: 0 };
const hole = { x: 80, y: 20, width: 1800, height: 1040 };

test.describe("which windows the glass can see", () => {
    test.it("keeps a tiled window that runs up to the frame", () => {
        assert.strictEqual(reaches(92, 32, 900, 1016, none, hole, 144, false), true);
    });

    test.it("skips a floating window far from every edge of glass", () => {
        assert.strictEqual(reaches(700, 300, 400, 300, none, hole, 144, false), false);
    });

    test.it("keeps a window whose blur would still bleed into the frame", () => {
        assert.strictEqual(reaches(1600, 300, 200, 200, none, hole, 144, false), true);
    });

    test.it("keeps every window while the glass reaches into the middle", () => {
        assert.strictEqual(reaches(700, 300, 400, 300, none, hole, 144, true), true);
    });

    test.it("skips windows outside the band a region names", () => {
        const band = { x: 0, y: 0, width: 1920, height: 120 };
        assert.strictEqual(reaches(100, 400, 600, 400, band, none, 144, false), false);
        assert.strictEqual(reaches(100, 60, 600, 400, band, none, 144, false), true);
    });

    test.it("skips a window that has no size yet", () => {
        assert.strictEqual(reaches(100, 100, 0, 0, none, none, 144, true), false);
    });

    test.it("asks again for a window that failed to show, less and less often", () => {
        assert.deepStrictEqual([0, 1, 2, 7, 500].map(retryAfter), [250, 500, 1000, 30000, 30000]);
    });
});
