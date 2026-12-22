const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../services/host.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { serviceOf, actionOf, enqueue } = new Function(`${src}\nreturn { serviceOf, actionOf, enqueue };`)();

test("an action names its service, and a bare setting belongs to settings", () => {
    assert.deepStrictEqual([serviceOf("display.setLevel"), actionOf("display.setLevel")], ["display", "setLevel"]);
    assert.strictEqual(serviceOf("mode"), "settings");
});

test("a dragged slider leaves one ask waiting, and never swallows another", () => {
    const ask = (name, body, latest) => ({ verb: "act", name, body, latest });
    const asks = [ask("display.setLevel", "1", true), ask("display.setLevel", "2", true), ask("clipboard.clear", "", false), ask("display.setLevel", "3", true)].reduce(enqueue, []);
    assert.deepStrictEqual(asks.map(a => a.body), ["2", "", "3"]);
});
