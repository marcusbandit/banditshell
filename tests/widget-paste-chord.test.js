const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "modules/desktop/paste-chord.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { terminalPaste } = new Function(`${src}\nreturn { terminalPaste };`)();

const V = 0x56;
const SHIFT = 0x02000000;
const CTRL = 0x04000000;
const ALT = 0x08000000;
const KEYPAD = 0x20000000;

test("pastes on the Ctrl+Shift+V that dictation sends when a terminal was focused", () => {
    assert.strictEqual(terminalPaste(V, CTRL | SHIFT), true);
    assert.strictEqual(terminalPaste(V, CTRL | SHIFT | KEYPAD), true);
});

test("leaves plain typing and other chords to the field", () => {
    assert.strictEqual(terminalPaste(V, SHIFT), false);
    assert.strictEqual(terminalPaste(V, CTRL), false);
    assert.strictEqual(terminalPaste(V, CTRL | SHIFT | ALT), false);
    assert.strictEqual(terminalPaste(0x43, CTRL | SHIFT), false);
});
