const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "services/track-artists.js"), "utf8").replace(/^\.pragma .*$/m, "");
const { spotifyIdOf, fromEmbed, shown } = new Function(src + "\nreturn { spotifyIdOf, fromEmbed, shown };")();

const page = artists => `<html><script id="__NEXT_DATA__" type="application/json">${JSON.stringify({
    props: { pageProps: { state: { data: { entity: { name: "A Song", artists } } } } }
})}</script></html>`;

test("every artist on the embed page is read, in order", () => {
    const html = page([{ name: "Alex Example", uri: "spotify:artist:1" }, { name: "Sam Sample", uri: "spotify:artist:2" }]);
    assert.deepStrictEqual(fromEmbed(html), ["Alex Example", "Sam Sample"]);
});

test("a page without the data, or with broken data, gives no artists", () => {
    assert.deepStrictEqual(fromEmbed("<html>rate limited</html>"), []);
    assert.deepStrictEqual(fromEmbed('<script id="__NEXT_DATA__">{oops</script>'), []);
    assert.deepStrictEqual(fromEmbed(page(null)), []);
    assert.deepStrictEqual(fromEmbed(""), []);
});

test("blank and repeated names are dropped", () => {
    assert.deepStrictEqual(fromEmbed(page([{ name: " Alex Example " }, { name: "" }, { name: "Alex Example" }, {}])), ["Alex Example"]);
});

test("all artists show when the player named the first of them", () => {
    assert.strictEqual(shown(["Alex Example", "Sam Sample"], "Alex Example"), "Alex Example, Sam Sample");
});

test("the player's own artist stays when the lookup is for another song", () => {
    assert.strictEqual(shown(["Alex Example", "Sam Sample"], "Someone Else"), "Someone Else");
    assert.strictEqual(shown([], "Alex Example"), "Alex Example");
    assert.strictEqual(shown(["Alex Example"], "Alex Example"), "Alex Example");
});

test("only Spotify track ids are taken", () => {
    assert.strictEqual(spotifyIdOf("/com/spotify/track/7so0lgd0zP2Sbgs2d7a1SZ"), "7so0lgd0zP2Sbgs2d7a1SZ");
    assert.strictEqual(spotifyIdOf("spotify:track:abc123"), "abc123");
    assert.strictEqual(spotifyIdOf("/com/spotify/episode/abc123"), "");
    assert.strictEqual(spotifyIdOf("/org/mpris/MediaPlayer2/firefox"), "");
});
