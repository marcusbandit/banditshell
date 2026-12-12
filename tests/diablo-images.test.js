const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "services/diablo-images.js"), "utf8").replace(/^\.pragma .*$/m, "");
const I = new Function(`${src}\nreturn { labelFor, quoted, headOf, unmarked, rewritten, urlOf, pieces, linked, standing, ordered, html, keysIn, spots, written, padded, rejoin, remember, readRemembered, readWhere };`)();

const a = { key: "t1", name: "image.png", linked: true };
const b = { key: "t2", name: "image-2.png", linked: true };
const notes = { key: "t3", name: "notes.pdf", linked: false };

test("every attached file gets a name of its own that can stand in brackets", () => {
    assert.strictEqual(I.labelFor("pasted-20261212-101500-42.png", []), "image.png");
    assert.strictEqual(I.labelFor("pasted-20261212-101501-43.png", ["image.png", "image-2.png"]), "image-3.png");
    assert.strictEqual(I.labelFor("my [old] shot?.jpg", []), "my old shot.jpg");
    assert.strictEqual(I.labelFor("[]", []), "file");
    assert.strictEqual(I.labelFor("Screenshot 3.21\u202fPM\u200d.png", []), "Screenshot 3.21 PM.png");
    assert.strictEqual(I.labelFor("pasted-20261212-101500-42.png", I.quoted("he said [image.png] [no")), "image-2.png");
    encodeURIComponent(I.labelFor(`${"x".repeat(99)}\ud83d\ude00.png`, []));
    assert.ok(I.labelFor(`${"x".repeat(300)}.png`, []).length < 120);
});

test("marks in a message become links only for files that came with it", () => {
    const parts = I.pieces("is [image-2.png] newer than [image.png]? [no] [[image.png]", [a, b]);
    assert.deepStrictEqual(parts.map(p => p.file ? p.file.key : p.text), ["is ", "t2", " newer than ", "t1", "? [no] [", "t1"]);
    assert.deepStrictEqual(I.pieces("[image.png]", []), [{ text: "[image.png]", file: null }]);
    assert.deepStrictEqual(I.pieces("", [a]), []);
});

test("a thumbnail stands while its link does, in the order of the text", () => {
    assert.deepStrictEqual(I.standing([a, notes, b], "[image-2.png] then [image.png]"), [b, a, notes]);
    assert.deepStrictEqual(I.standing([a, notes, b], "only [image.png]"), [a, notes]);
    assert.deepStrictEqual(I.ordered([a, notes, b], "only [image-2.png]"), [b, a, notes]);
});

test("the text with its links survives the editor", () => {
    const text = "a  <b> & [image.png]\nnext [image-2.png]";
    const markup = I.html(I.pieces(text, [a, b]), "file:///blank.png", () => 80, 20);
    assert.deepStrictEqual(I.keysIn(markup), ["t1", "t2"]);
    assert.ok(markup.includes("a  &lt;b&gt; &amp; "));
    const plain = "a  <b> & \ufffc\u2028next\u00a0\ufffc";
    const found = I.spots(plain, I.keysIn(markup));
    assert.deepStrictEqual(found.map(s => s.at), [9, 16]);
    assert.strictEqual(I.written(plain, found, { t1: "image.png", t2: "image-2.png" }), text);
    assert.strictEqual(I.written("x\ufffc", [], {}), "x");
});

test("a pasted image keeps one space to the words beside it", () => {
    assert.deepStrictEqual(I.padded("", ""), { before: "", after: " " });
    assert.deepStrictEqual(I.padded("d", "x"), { before: " ", after: " " });
    assert.deepStrictEqual(I.padded(" ", " "), { before: "", after: "" });
    assert.deepStrictEqual(I.padded("a", "\n"), { before: " ", after: " " });
});

test("a draft handed to a window that has the same names gets new ones", () => {
    const got = I.rejoin("see [image.png] and [image-2.png]", [{ path: "/a.png", name: "image.png" }, { path: "/b.png", name: "image-2.png" }], ["image.png"]);
    assert.deepStrictEqual(got.files, [{ path: "/a.png", name: "image-2.png", id: "" }, { path: "/b.png", name: "image-2-2.png", id: "" }]);
    assert.strictEqual(got.draft, "see [image-2.png] and [image-2-2.png]");
    assert.deepStrictEqual(I.rejoin("hi", [{ path: "/x/old.png", name: "" }], []), { files: [{ path: "/x/old.png", name: "old.png", id: "" }], draft: "hi" });
});

test("a name counts as a call only outside the marks", () => {
    const milim = { key: "t4", name: "milim.png", linked: true };
    assert.strictEqual(I.unmarked("[milim.png] is this her?", [milim]), "is this her?");
    assert.strictEqual(I.headOf("[milim.png] [image.png] Milim, look", [milim, a]), "[milim.png] [image.png] ");
    assert.strictEqual(I.unmarked("[milim.png] hi", []), "[milim.png] hi");
    assert.strictEqual(I.rewritten("new words", [a, notes]), "[image.png] new words");
});

test("a path with odd characters still opens", () => {
    assert.strictEqual(I.urlOf("/a b/c#1 %25.png"), "file:///a%20b/c%231%20%2525.png");
    assert.strictEqual(I.urlOf(""), "");
});

test("where an image came from is kept for the newest ones", () => {
    const rows = I.remember(I.remember(I.remember([], "1", "/a", 2), "2", "/b", 2), "1", "/c", 2);
    assert.deepStrictEqual(rows, [{ id: "2", path: "/b" }, { id: "1", path: "/c" }]);
    assert.deepStrictEqual(I.remember(rows, "3", "/d", 2).map(r => r.id), ["1", "3"]);
    assert.deepStrictEqual(I.readRemembered(JSON.stringify(rows)), rows);
    assert.deepStrictEqual(I.readRemembered("junk"), []);
    assert.strictEqual(I.readWhere('{"path":"/srv/files/1/image.png","host":"hubbox"}'), "hubbox:/srv/files/1/image.png");
    assert.strictEqual(I.readWhere("<html>"), "");
});
