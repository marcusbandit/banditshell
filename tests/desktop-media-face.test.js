const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "modules/desktop/media-face.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Face = new Function(`${src}\nreturn { kindOf, needsArt, band, placeIn, thumbAspect };`)();

const browser = url => ({ bus: "org.mpris.MediaPlayer2.firefox.instance_1_23", identity: "Mozilla Firefox", entry: "firefox", url, aspect: 0 });

test.describe("kindOf", () => {
    test.it("calls Spotify music whatever its art looks like", () => {
        assert.strictEqual(Face.kindOf({ bus: "org.mpris.MediaPlayer2.spotify", identity: "Spotify", entry: "spotify", aspect: 1.78 }), "music");
    });

    test.it("calls a YouTube watch page video and YouTube Music music", () => {
        assert.strictEqual(Face.kindOf(browser("https://www.youtube.com/watch?v=abc123")), "video");
        assert.strictEqual(Face.kindOf(browser("https://youtu.be/abc123")), "video");
        assert.strictEqual(Face.kindOf(browser("https://music.youtube.com/watch?v=abc123")), "music");
    });

    test.it("lets the page beat the art in a browser", () => {
        assert.strictEqual(Face.kindOf({ ...browser("https://soundcloud.com/example/track"), aspect: 1.78 }), "music");
        assert.strictEqual(Face.kindOf({ ...browser("https://m.youtube.com/watch?v=abc"), aspect: 1 }), "video");
    });

    test.it("falls back on the art's shape when the page says nothing", () => {
        assert.strictEqual(Face.kindOf({ ...browser(""), aspect: 1.78 }), "video");
        assert.strictEqual(Face.kindOf({ ...browser("https://example.com/player"), aspect: 1 }), "music");
    });

    test.it("reads a video player's square cover art as music and no art as video", () => {
        const mpv = { bus: "org.mpris.MediaPlayer2.mpv", identity: "mpv Media Player", entry: "mpv" };
        assert.strictEqual(Face.kindOf({ ...mpv, aspect: 1 }), "music");
        assert.strictEqual(Face.kindOf({ ...mpv, aspect: 0 }), "video");
    });

    test.it("treats an unknown player with no art as music", () => {
        assert.strictEqual(Face.kindOf({ bus: "org.mpris.MediaPlayer2.example", identity: "Example Player" }), "music");
        assert.strictEqual(Face.kindOf(null), "music");
    });
});

test.describe("needsArt", () => {
    test.it("skips measuring the art only when the player is surely music", () => {
        assert.strictEqual(Face.needsArt({ bus: "org.mpris.MediaPlayer2.spotify", identity: "Spotify" }), false);
        assert.strictEqual(Face.needsArt(browser("https://www.youtube.com/watch?v=abc123")), true);
        assert.strictEqual(Face.needsArt({ bus: "org.mpris.MediaPlayer2.mpv", identity: "mpv Media Player" }), true);
    });
});

const line = (start, text) => ({ start, end: start + 2, gap: false, text });
const gap = start => ({ start, end: start + 4, gap: true, text: "" });

test.describe("band", () => {
    const lines = [gap(0), line(4, "first line"), line(6, "second line"), gap(8), line(12, "third line")];
    const shape = Face.band(lines);

    test.it("keeps only the sung lines as rows", () => {
        assert.deepStrictEqual(shape.texts, ["first line", "second line", "third line"]);
    });

    test.it("waits before the first row during the opening gap", () => {
        assert.deepStrictEqual(Face.placeIn(lines, shape, 0), { row: -1, sung: false });
        assert.deepStrictEqual(Face.placeIn(lines, shape, -1), { row: -1, sung: false });
    });

    test.it("lights the line being sung and keeps the one after it next", () => {
        assert.deepStrictEqual(Face.placeIn(lines, shape, 1), { row: 0, sung: true });
        assert.deepStrictEqual(Face.placeIn(lines, shape, 2), { row: 1, sung: true });
        assert.deepStrictEqual(Face.placeIn(lines, shape, 4), { row: 2, sung: true });
    });

    test.it("holds the last sung line unlit through an instrumental break", () => {
        assert.deepStrictEqual(Face.placeIn(lines, shape, 3), { row: 1, sung: false });
    });

    test.it("skips blank lines that are not marked as gaps", () => {
        const odd = [line(1, "one"), line(3, "  "), line(5, "two")];
        const s = Face.band(odd);
        assert.deepStrictEqual(s.texts, ["one", "two"]);
        assert.deepStrictEqual(Face.placeIn(odd, s, 1), { row: 0, sung: false });
        assert.deepStrictEqual(Face.placeIn(odd, s, 2), { row: 1, sung: true });
    });

    test.it("has nothing to show for no lyrics", () => {
        assert.deepStrictEqual(Face.band([]).texts, []);
        assert.deepStrictEqual(Face.band(undefined).texts, []);
    });
});

test.describe("thumbAspect", () => {
    test.it("keeps a real shape, assumes 16:9 when unknown and bounds the extremes", () => {
        assert.ok(Math.abs(Face.thumbAspect(1.6) - 1.6) < 1e-9);
        assert.ok(Math.abs(Face.thumbAspect(0) - 16 / 9) < 1e-9);
        assert.strictEqual(Face.thumbAspect(0.5), 1);
        assert.strictEqual(Face.thumbAspect(4), 2.4);
    });
});
