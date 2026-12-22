const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const load = (file, names, deps = {}) => new Function(...Object.keys(deps), fs.readFileSync(path.join(ROOT, file), "utf8").replace(/^\.(pragma|import) .*$/mg, "") + `\nreturn { ${names.join(", ")} };`)(...Object.values(deps));
const Anomalies = load("modules/sidebar/anomalies.js", ["list", "split", "slotsIn", "tip", "droppedTitle", "merge", "without", "airplaneOn", "modeEntry"]);
const Catalogue = load("modules/settings/catalogue.js", ["PAGES", "PAGE_BY_ID", "ROWS", "ROW_BY_KEY", "labelOf", "pageOf"]);
const Places = load("modules/settings/places.js", ["resolve"], { Catalogue });
const Scrolling = load("modules/sidebar/scrolling.js", ["scrolled", "brightnessStep"]);

const calm = {
    battery: true,
    batteryPercent: 80,
    charging: false,
    batteryIcon: "battery_5_bar",
    micShown: true,
    micStreams: false,
    micMuted: false,
    recording: false,
    vpn: false,
    awake: false,
    wifiAvailable: true,
    wifiOn: true,
    bluetoothAvailable: true,
    bluetoothOn: true,
    modeIcon: "",
    quiet: false,
    update: "idle",
    updateMode: "new",
    diverged: false
};

const keys = (state, slots) => Anomalies.list(Object.assign({}, calm, state), slots).map(e => e.key);

test("a calm machine shows nothing", () => {
    assert.deepStrictEqual(keys({}), []);
    assert.deepStrictEqual(Anomalies.list(undefined), []);
    assert.deepStrictEqual(Anomalies.list({}), []);
});

test("an update button set to always stays, dimly, and gives way first", () => {
    const [mark] = Anomalies.list(Object.assign({}, calm, { updateMode: "always" }));
    assert.deepStrictEqual([mark.key, mark.tone, mark.opens], ["update", "dim", { menu: "update" }]);
    assert.deepStrictEqual(keys({ updateMode: "always", vpn: true }, 1), ["vpn"]);
    assert.deepStrictEqual(keys({ updateMode: "never", update: "available" }), []);
});

test("battery shows under twenty percent and not at twenty", () => {
    assert.deepStrictEqual(keys({ batteryPercent: 19 }), ["battery"]);
    assert.deepStrictEqual(keys({ batteryPercent: 20 }), []);
    assert.deepStrictEqual(keys({ batteryPercent: 0 }), ["battery"]);
});

test("a battery the shell calls low is a warning until it charges, otherwise it is only worth knowing", () => {
    const low = Anomalies.list(Object.assign({}, calm, { batteryPercent: 12, batteryLow: true }))[0];
    assert.strictEqual(low.tone, "warning");
    assert.strictEqual(low.icon, "battery_5_bar");
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { batteryPercent: 18 }))[0].tone, "notice");
    const charging = Anomalies.list(Object.assign({}, calm, { batteryPercent: 12, batteryLow: true, charging: true }))[0];
    assert.strictEqual(charging.tone, "notice");
    assert.match(charging.title, /charging/);
});

test("a hidden or missing battery never shows", () => {
    assert.deepStrictEqual(keys({ battery: false, batteryPercent: 3 }), []);
    assert.deepStrictEqual(keys({ battery: false, batteryPercent: NaN }), []);
    assert.deepStrictEqual(keys({ batteryPercent: undefined }), []);
});

test("the microphone shows only while something listens, live or muted", () => {
    assert.deepStrictEqual(keys({ micMuted: true }), []);
    assert.deepStrictEqual(keys({ micStreams: true }), ["mic"]);
    const live = Anomalies.list(Object.assign({}, calm, { micStreams: true }))[0];
    assert.deepStrictEqual([live.icon, live.tone], ["mic", "alarm"]);
    const muted = Anomalies.list(Object.assign({}, calm, { micStreams: true, micMuted: true }))[0];
    assert.deepStrictEqual([muted.icon, muted.tone], ["mic_off", "notice"]);
    assert.deepStrictEqual(keys({ micStreams: true, micShown: false }), []);
});

test("recording, vpn and quiet each show on their own", () => {
    assert.deepStrictEqual(keys({ recording: true }), ["recording"]);
    assert.deepStrictEqual(keys({ vpn: true }), ["vpn"]);
    assert.deepStrictEqual(keys({ quiet: true }), ["quiet"]);
});

test("a keyboard with several layouts always shows its code, dim on the first and light on the rest", () => {
    assert.deepStrictEqual(keys({ layout: "" }), []);
    const home = Anomalies.list(Object.assign({}, calm, { layout: "DK", layoutAway: false, layoutName: "Danish" }))[0];
    assert.strictEqual(home.key, "layout");
    assert.strictEqual(home.text, "DK");
    assert.strictEqual(home.tone, "dim");
    const away = Anomalies.list(Object.assign({}, calm, { layout: "US", layoutAway: true, layoutName: "English (US)" }))[0];
    assert.strictEqual(away.tone, "notice");
    assert.strictEqual(Anomalies.tip(away), "English (US) keyboard, click to switch");
    assert.deepStrictEqual(away.opens, { cycles: "layout" });
});

test("keep-awake shows a coffee mark only while it is on", () => {
    assert.deepStrictEqual(keys({ awake: true }), ["awake"]);
    const awake = Anomalies.list(Object.assign({}, calm, { awake: true }))[0];
    assert.deepStrictEqual([awake.icon, awake.title], ["coffee", "Keeping awake"]);
});

test("a mode icon stands in for quiet instead of doubling it", () => {
    assert.deepStrictEqual(keys({ modeIcon: "target", quiet: true }), ["mode"]);
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { modeIcon: "target" }))[0].icon, "target");
});

test("airplane means every radio the machine has is off", () => {
    assert.ok(Anomalies.airplaneOn(Object.assign({}, calm, { wifiOn: false, bluetoothOn: false })));
    assert.ok(Anomalies.airplaneOn(Object.assign({}, calm, { wifiOn: false, bluetoothAvailable: false })));
    assert.ok(!Anomalies.airplaneOn(Object.assign({}, calm, { wifiOn: false })));
    assert.ok(!Anomalies.airplaneOn(Object.assign({}, calm, { wifiAvailable: false, wifiOn: false, bluetoothOn: false })));
    assert.deepStrictEqual(keys({ wifiOn: false, bluetoothOn: false }), ["airplane"]);
});

test("updates show by state, stuck ones as warnings, and never when the button is off", () => {
    assert.deepStrictEqual(keys({ update: "idle" }), []);
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { update: "updated" }))[0].icon, "download_done");
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { update: "downloading" }))[0].icon, "cloud_download");
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { update: "available" }))[0].icon, "system_update_alt");
    const stuck = Anomalies.list(Object.assign({}, calm, { update: "available", diverged: true }))[0];
    assert.deepStrictEqual([stuck.icon, stuck.tone], ["sync_problem", "warning"]);
    assert.strictEqual(Anomalies.list(Object.assign({}, calm, { update: "failed" }))[0].tone, "warning");
    assert.deepStrictEqual(keys({ update: "failed", updateMode: "never" }), []);
});

test("the rail keeps a mark through every step of an update and after a rollback", () => {
    const mark = update => Anomalies.list(Object.assign({}, calm, { update }))[0];
    for (const update of ["downloading", "verifying", "restarting"])
        assert.strictEqual(mark(update).icon, "cloud_download");
    assert.deepStrictEqual([mark("updated").icon, mark("updated").title], ["download_done", "Update ready"]);
    assert.deepStrictEqual([mark("rolledback").icon, mark("rolledback").tone], ["sync_problem", "warning"]);
    assert.strictEqual(mark("rolledback").opens.menu, "update");
});

test("a wired link that works keeps Wi-Fi being off from reading as airplane mode", () => {
    assert.ok(!Anomalies.airplaneOn(Object.assign({}, calm, { wifiOn: false, bluetoothOn: false, wiredConnected: true })));
    assert.deepStrictEqual(keys({ wifiOn: false, wiredConnected: true, bluetoothAvailable: false }), []);
});

test("the mode mark names the mode, and a quiet mark with no mode opens the do not disturb row", () => {
    const named = Anomalies.modeEntry({ modeIcon: "sports_esports", modeName: "Gaming" });
    assert.strictEqual(Anomalies.tip(named), "Gaming mode, click for modes");
    assert.strictEqual(Anomalies.modeEntry({ modeIcon: "target" }).title, "Mode on");
    const quiet = Anomalies.modeEntry({ quiet: true });
    assert.deepStrictEqual(quiet.opens, { settings: "modes", row: "dnd" });
    assert.strictEqual(Anomalies.modeEntry({}), null);
});

test("only a live microphone or a screen recording sounds the alarm, and no mark wears the accent", () => {
    const every = [
        { batteryPercent: 5, batteryLow: true }, { batteryPercent: 5, batteryLow: true, charging: true }, { micStreams: true }, { micStreams: true, micMuted: true },
        { recording: true }, { vpn: true }, { awake: true }, { wifiOn: false, bluetoothOn: false }, { modeIcon: "target" }, { quiet: true },
        { update: "available" }, { update: "downloading" }, { update: "updated" }, { update: "failed" }, { update: "available", diverged: true },
        { layout: "US", layoutAway: true }, { layout: "DK" }
    ].map(state => Anomalies.list(Object.assign({}, calm, state))[0]);
    assert.deepStrictEqual(every.filter(e => e.tone === "alarm").map(e => e.key), ["mic", "recording"]);
    assert.deepStrictEqual(every.filter(e => !["alarm", "warning", "notice"].includes(e.tone)).map(e => e.key), ["layout"]);
});

test("when too many things are unusual, privacy and attention stay and the order holds", () => {
    const all = { batteryPercent: 5, micStreams: true, recording: true, vpn: true, wifiOn: false, bluetoothOn: false, quiet: true, update: "available" };
    assert.deepStrictEqual(keys(all, 5), ["battery", "mic", "recording", "quiet"]);
    const crowd = { quiet: true, vpn: true, update: "failed", batteryPercent: 5, recording: true, micStreams: true };
    assert.deepStrictEqual(keys(crowd, 5), ["battery", "mic", "recording", "quiet"]);
    assert.deepStrictEqual(keys({ modeIcon: "target", vpn: true, awake: true, wifiOn: false, bluetoothOn: false, update: "failed" }, 5), ["vpn", "awake", "airplane", "mode", "update"]);
    assert.deepStrictEqual(keys({ modeIcon: "target", vpn: true, awake: true, wifiOn: false, bluetoothOn: false, update: "failed" }, 4), ["vpn", "mode", "update"]);
    assert.deepStrictEqual(keys({ batteryPercent: 5, charging: true, vpn: true, awake: true, wifiOn: false, bluetoothOn: false, quiet: true }, 4), ["vpn", "airplane", "quiet"]);
    assert.deepStrictEqual(keys({ vpn: true, awake: true, layout: "US", layoutAway: true }, 2), ["layout"]);
    const home = Anomalies.list(Object.assign({}, calm, { layout: "DK" }))[0];
    assert.ok(everyMark().filter(e => e.key !== "layout").every(e => e.rank < home.rank));
    const tight = Anomalies.split(Object.assign({}, calm, { micStreams: true, recording: true, vpn: true, layout: "DK" }), 3);
    assert.deepStrictEqual([tight.kept.map(e => e.key), tight.dropped], [["mic", "recording", "vpn"], []]);
    assert.deepStrictEqual(keys({ micStreams: true, recording: true, vpn: true, layout: "DK" }, 4), ["mic", "recording", "vpn", "layout"]);
    assert.deepStrictEqual(keys(all, 2), ["mic"]);
    assert.deepStrictEqual(keys(all, 1), []);
});

test("every mark shows while the rail has room, and the count only takes a slot when one is dropped", () => {
    const all = { batteryPercent: 5, micStreams: true, recording: true, vpn: true, wifiOn: false, bluetoothOn: false, quiet: true, update: "available" };
    assert.strictEqual(keys(all).length, 7);
    assert.strictEqual(keys(all, 7).length, 7);
    assert.strictEqual(keys(all, 6).length, 5);
    assert.strictEqual(Anomalies.slotsIn(400, 33), 12);
    assert.strictEqual(Anomalies.slotsIn(33, 33), 1);
    assert.strictEqual(Anomalies.slotsIn(32, 33), 0);
    assert.strictEqual(Anomalies.slotsIn(-50, 33), 0);
    assert.strictEqual(Anomalies.slotsIn(Infinity, 33), Infinity);
    assert.strictEqual(Anomalies.slotsIn(400, 0), Infinity);
});

test("a rail with no room under the pips keeps no mark there", () => {
    const all = { batteryPercent: 5, micStreams: true, recording: true, vpn: true };
    const none = Anomalies.split(Object.assign({}, calm, all), Anomalies.slotsIn(-40, 33));
    assert.deepStrictEqual([none.kept, none.dropped.length], [[], 4]);
    assert.deepStrictEqual(Anomalies.split(Object.assign({}, calm, { vpn: true }), 0).kept, []);
});

const alone = [{ batteryPercent: 5 }, { micStreams: true }, { recording: true }, { vpn: true }, { awake: true }, { wifiOn: false, bluetoothOn: false }, { quiet: true }, { update: "available" }, { modeIcon: "target" }, { layout: "US", layoutAway: true, layoutName: "English (US)" }];
const everyMark = () => alone.flatMap(one => Anomalies.list(Object.assign({}, calm, one)));

test("every mark opens what controls it, and its hover says what a press does", () => {
    const opens = {};
    for (const e of everyMark())
        opens[e.key] = e.opens;
    assert.deepStrictEqual(opens, {
        battery: { menu: "battery" },
        mic: { menu: "audio" },
        recording: { stops: "recording" },
        vpn: { settings: "vpn" },
        awake: { stops: "awake" },
        airplane: { menu: "network" },
        quiet: { settings: "modes", row: "dnd" },
        update: { menu: "update" },
        mode: { settings: "modes" },
        layout: { cycles: "layout" }
    });
    for (const e of everyMark()) {
        assert.match(Anomalies.tip(e), /^[^,]+(, [^,]+)?, click (to|for) [a-z ]+$/, e.key);
        assert.doesNotMatch(e.title, /click/);
    }
    for (const e of Anomalies.list(Object.assign({}, calm, { recording: true, awake: true })))
        assert.match(Anomalies.tip(e), /click to stop$/);
    assert.strictEqual(Anomalies.tip(null), "");
});

test("every settings page and row a mark opens exists in Settings", () => {
    for (const e of everyMark().filter(m => m.opens.settings)) {
        assert.ok(Places.resolve(e.opens.settings), e.opens.settings);
        if (e.opens.row)
            assert.ok(Places.resolve(e.opens.row)?.row, e.opens.row);
    }
});

test("the marks the cap drops are counted and named, and none when all fit", () => {
    const crowd = Object.assign({}, calm, { batteryPercent: 5, micStreams: true, recording: true, vpn: true, quiet: true, update: "available" });
    const gone = Anomalies.split(crowd, 5).dropped;
    assert.deepStrictEqual(gone.map(e => e.key), ["vpn", "update"]);
    assert.deepStrictEqual(Anomalies.split(crowd, 5).kept, Anomalies.list(crowd, 5));
    assert.strictEqual(Anomalies.list(crowd, 5).length + gone.length, 6);
    assert.strictEqual(Anomalies.droppedTitle(gone), "2 more: VPN on · Update available");
    assert.deepStrictEqual(Anomalies.split(Object.assign({}, calm, { vpn: true }), 5).dropped, []);
    assert.deepStrictEqual(Anomalies.split(crowd).dropped, []);
    assert.strictEqual(Anomalies.droppedTitle([]), "");
});

test("held marks fade out instead of vanishing, and come back in place", () => {
    const a = { key: "vpn", icon: "vpn_lock", tone: "notice" };
    const b = { key: "mic", icon: "mic", tone: "alarm" };
    let held = Anomalies.merge([], [a, b]);
    assert.deepStrictEqual(held.map(e => [e.key, e.present]), [["vpn", true], ["mic", true]]);
    held = Anomalies.merge(held, [b]);
    assert.deepStrictEqual(held.map(e => [e.key, e.present]), [["vpn", false], ["mic", true]]);
    held = Anomalies.merge(held, [a, b]);
    assert.deepStrictEqual(held.map(e => [e.key, e.present]), [["vpn", true], ["mic", true]]);
});

test("a settled ghost is dropped and a present mark never is", () => {
    const held = Anomalies.merge(Anomalies.merge([], [{ key: "vpn" }, { key: "mic" }]), [{ key: "mic" }]);
    assert.deepStrictEqual(Anomalies.without(held, "vpn").map(e => e.key), ["mic"]);
    assert.deepStrictEqual(Anomalies.without(held, "mic").map(e => e.key), ["vpn", "mic"]);
});

test("scrolling steps a level by notches, flips for natural scroll and stays in range", () => {
    assert.strictEqual(Scrolling.scrolled(0.5, 120, false, 0.05, 1), 0.55);
    assert.strictEqual(Scrolling.scrolled(0.5, -120, false, 0.05, 1), 0.45);
    assert.strictEqual(Scrolling.scrolled(0.5, 120, true, 0.05, 1), 0.45);
    assert.strictEqual(Scrolling.scrolled(0.98, 240, false, 0.05, 1), 1);
    assert.strictEqual(Scrolling.scrolled(0.02, -240, false, 0.05, 1), 0);
    assert.strictEqual(Scrolling.scrolled(1.4, 120, false, 0.05, 1.5), 1.45);
    assert.strictEqual(Scrolling.scrolled(0.5, 30, false, 0.04, 1), 0.51);
});

test("a level that has a floor never scrolls below it, and the brightness step is its own", () => {
    assert.strictEqual(Scrolling.scrolled(0.1, -240, false, Scrolling.brightnessStep, 1, 0.05), 0.05);
    assert.strictEqual(Scrolling.scrolled(0.05, -120, false, Scrolling.brightnessStep, 1, 0.05), 0.05);
    assert.strictEqual(Scrolling.scrolled(0.05, 120, false, Scrolling.brightnessStep, 1, 0.05), 0.1);
    assert.strictEqual(Scrolling.brightnessStep, 0.05);
});
