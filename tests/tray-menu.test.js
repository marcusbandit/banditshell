const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.resolve(__dirname, "../modules/menu/content/tray-menu.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { tidy, leaves } = new Function(src + "\nreturn { tidy, leaves };")();

const line = { isSeparator: true, text: "" };
const row = text => ({ isSeparator: false, text: text });
const read = list => {
    const { shown, apart } = tidy(list);
    return shown.map((entry, i) => (apart[i] ? "| " : "") + entry.text);
};

test("a run of separators splits once, and none lead or trail", () => {
    assert.deepStrictEqual(read([line, row("New"), line, line, row("Quit"), line]), ["New", "| Quit"]);
});

test("an entry with no words is dropped and keeps the split around it", () => {
    assert.deepStrictEqual(read([row(""), row("Show"), line, row("  "), row("Exit")]), ["Show", "| Exit"]);
});

test("only a row that ends the app is an alarm", () => {
    assert.deepStrictEqual(["Quit Discord", "exit", "Quiet", "Show"].map(leaves), [true, true, false, false]);
});
