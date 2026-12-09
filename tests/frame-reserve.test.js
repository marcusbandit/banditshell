const test = require("node:test");
const assert = require("node:assert");
const { call } = require("../modules/frame-reserve.js");

test("the reserve names each side and quotes the output", () => {
    assert.strictEqual(call("HDMI-A-1", { top: 10, right: 10, bottom: 10, left: 62 }),
        'hl.monitor({ output = "HDMI-A-1", reserved = { top = 10, right = 10, bottom = 10, left = 62 } })');
});

test("no reserve clears every side", () => {
    assert.strictEqual(call("DP-2", null), 'hl.monitor({ output = "DP-2", reserved = { top = 0, right = 0, bottom = 0, left = 0 } })');
});

test("odd values become whole non-negative pixels", () => {
    assert.match(call("DP-1", { top: 10.6, right: -4, bottom: "x" }), /top = 11, right = 0, bottom = 0, left = 0/);
});

test("a quote in an output name cannot break out of the string", () => {
    assert.match(call('a"b', null), /output = "a\\"b"/);
});
