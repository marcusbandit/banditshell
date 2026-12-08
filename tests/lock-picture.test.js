const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "services/lock-picture.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { pictureAt } = new Function(src + "\nreturn { pictureAt };")();

test.describe("lock picture rotation", () => {
    test.it("shows the desktop wallpaper before the first turn", () => {
        assert.strictEqual(pictureAt(["a", "b"], "b", 0), "b");
    });

    test.it("steps on from the desktop wallpaper and wraps", () => {
        assert.strictEqual(pictureAt(["a", "b", "c"], "b", 1), "c");
        assert.strictEqual(pictureAt(["a", "b", "c"], "b", 2), "a");
        assert.strictEqual(pictureAt(["a", "b", "c"], "b", 3), "b");
    });

    test.it("starts at the first picture when the current one is not in the list", () => {
        assert.strictEqual(pictureAt(["a", "b"], "z", 1), "a");
        assert.strictEqual(pictureAt(["a", "b"], "z", 3), "a");
    });

    test.it("keeps the current picture when there is nothing to rotate to", () => {
        assert.strictEqual(pictureAt([], "z", 4), "z");
        assert.strictEqual(pictureAt(undefined, "z", 4), "z");
    });
});
