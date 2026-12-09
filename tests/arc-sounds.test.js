const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const Sounds = new Function(fs.readFileSync(path.join(__dirname, "../modules/arc/arc-sounds.js"), "utf8") + "\nreturn { helper };")();

test("the sound helper gets the volume first, then every cue file", () => {
    assert.deepStrictEqual(Sounds.helper("/shell/bin/bs-sound", 0.55, ["/shell/a.wav", "/shell/b c.wav"]), ["/shell/bin/bs-sound", "0.55", "/shell/a.wav", "/shell/b c.wav"]);
});
