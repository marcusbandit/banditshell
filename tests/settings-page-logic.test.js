const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const PAGES = path.resolve(__dirname, "../modules/settings/window/pages");

function lib(file, names, deps = {}) {
    const src = fs.readFileSync(path.join(PAGES, file), "utf8").replace(/^\.(pragma|import) .*$/mg, "");
    return new Function(...Object.keys(deps), `${src}\nreturn { ${names.join(", ")} };`)(...Object.values(deps));
}

const Away = lib("power/away.js", ["STOPS", "shareOf", "stopAt", "stepped", "settled"]);
const Samples = lib("apps/samples.js", ["ordered"]);

test("a later stage never comes before an earlier one", () => {
    const from = { lock: 5, screensOff: 10, sleep: 30 };
    assert.deepStrictEqual(Away.settled(from, "lock", 15), { lock: 15, screensOff: 15, sleep: 30 });
    assert.deepStrictEqual(Away.settled(from, "sleep", 3), { lock: 3, screensOff: 3, sleep: 3 });
    assert.deepStrictEqual(Away.settled(from, "screensOff", 60), { lock: 5, screensOff: 60, sleep: 60 });
});

test("a stage set to never leaves the others alone", () => {
    const from = { lock: 0, screensOff: 10, sleep: 30 };
    assert.deepStrictEqual(Away.settled(from, "screensOff", 0), { lock: 0, screensOff: 0, sleep: 30 });
    assert.deepStrictEqual(Away.settled(from, "sleep", 5), { lock: 0, screensOff: 5, sleep: 5 });
});

test("every stop on the time line comes back from its own place", () => {
    for (const minutes of Away.STOPS)
        assert.strictEqual(Away.stopAt(Away.shareOf(minutes)), minutes);
});

test("a step moves to the next stop, from a time between two as well", () => {
    assert.strictEqual(Away.stepped(5, 1), 10);
    assert.strictEqual(Away.stepped(7, 1), 10);
    assert.strictEqual(Away.stepped(7, -1), 5);
    assert.strictEqual(Away.stepped(1, -1), 1);
    assert.strictEqual(Away.stepped(120, 1), 0);
    assert.strictEqual(Away.stepped(0, 1), 0);
    assert.strictEqual(Away.stepped(0, -1), 120);
});

test("the drawn files follow sort, order and hidden", () => {
    const names = (...how) => Samples.ordered(...how).map(i => i.name);
    assert.deepStrictEqual(names("name", false, false), ["Music", "Photos", "beach.jpg", "film.mp4", "notes.md", "song.flac"]);
    assert.strictEqual(names("size", false, false)[2], "film.mp4");
    assert.strictEqual(names("mtime", true, false)[2], "beach.jpg");
    assert.ok(names("name", false, true).includes(".config"));
});

const Boards = lib("../../boards.js", ["keyName"]);
const Shortcuts = lib("input/shortcuts.js", ["chordOf", "clash", "found", "forFiles", "toggled"], { Boards });

test("the same keys in another order clash, in the same mode only", () => {
    const list = [
        { id: "a", name: "Lock the screen", combo: "Super L" },
        { id: "b", name: "Close window", combo: "Ctrl Super Q" },
        { id: "c", name: "Resize left", combo: "L", mode: "resize" }
    ];
    assert.strictEqual(Shortcuts.clash(list, list[0], "Super Ctrl Q").id, "b");
    assert.strictEqual(Shortcuts.clash(list, list[1], "Super Ctrl Q"), null);
    assert.strictEqual(Shortcuts.clash(list, list[0], "L"), null);
    assert.strictEqual(Shortcuts.clash(list, list[0], ""), null);
});

test("shortcuts are found by their words, their keys and the keys held down", () => {
    const list = [
        { id: "a", name: "Lock the screen", combo: "Super L" },
        { id: "b", name: "Close window", combo: "Super Q" }
    ];
    const ids = (text, held) => Shortcuts.found(list, text, held).map(e => e.id);
    assert.deepStrictEqual(ids("lock", []), ["a"]);
    assert.deepStrictEqual(ids("super+q", []), ["b"]);
    assert.deepStrictEqual(ids("", ["super"]), ["a", "b"]);
    assert.deepStrictEqual(ids("close", ["l"]), []);
});

test("Files gets the sign on the key, never the key's Hyprland name", () => {
    assert.strictEqual(Shortcuts.forFiles("Ctrl slash"), "Ctrl /");
    assert.strictEqual(Shortcuts.forFiles("Ctrl comma"), "Ctrl ,");
});
