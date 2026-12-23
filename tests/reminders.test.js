import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/reminders.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, String, Array, JSON, Object, RegExp, isFinite };
    vm.createContext(ctx);
    vm.runInContext(src, ctx);
    return ctx;
}

const Logic = loadLogic();
const plain = v => JSON.parse(JSON.stringify(v));
const T0 = Date.parse("2030-01-10T12:00:00Z") / 1000;
const iso = s => new Date((T0 + s) * 1000).toISOString();
const row = (id, s, text = "Tea") => ({ key: `${id}@${T0 + s}`, text, kind: "remind", due: T0 + s });

test("parse keeps valid rows and keys them by id and due time", () => {
    const got = plain(Logic.parse(JSON.stringify({ reminders: [
        { id: 3, text: "Tea\n now", kind: "remind", next_due_utc: iso(60) },
        { id: 4, text: "Run it", kind: "task", next_due_utc: iso(120) },
        { id: 5, text: "Broken", next_due_utc: "soon" },
        null
    ] })));
    assert.deepEqual(got, [
        { key: `3@${T0 + 60}`, text: "Tea now", kind: "remind", due: T0 + 60 },
        { key: `4@${T0 + 120}`, text: "Run it", kind: "task", due: T0 + 120 }
    ]);
});

test("parse refuses text that is not a list", () => {
    assert.equal(Logic.parse("{}"), null);
    assert.equal(Logic.parse("null"), null);
    assert.equal(Logic.parse("[]"), null);
    assert.equal(Logic.parse("nope"), null);
    assert.equal(Logic.parse(""), null);
});

test("a reminder the service dropped at its due time stays as due during the grace window", () => {
    const kept = [row(1, -10), row(2, 300)];
    assert.deepEqual(plain(Logic.merge(kept, [row(2, 300)], T0)).map(r => r.key), [row(1, -10).key, row(2, 300).key]);
    assert.deepEqual(plain(Logic.merge(kept, [row(2, 300)], T0 + 295)).map(r => r.key), [row(2, 300).key]);
});

test("a reminder dropped before its due time is gone at once", () => {
    assert.deepEqual(plain(Logic.merge([row(1, 120)], [], T0)), []);
});

test("a daily reminder that moved to tomorrow keeps today's row as due", () => {
    const got = plain(Logic.merge([row(6, -5)], [row(6, 86395)], T0)).map(r => r.key);
    assert.deepEqual(got, [row(6, -5).key, row(6, 86395).key]);
});

test("shown only includes reminders that are due now and within the grace window", () => {
    const rows = [row(1, -301), row(2, -299), row(3, 0), row(4, 1), row(5, 3600)];
    assert.deepEqual(plain(Logic.shown(rows, T0)).map(r => r.key), [row(2, -299).key, row(3, 0).key]);
});

test("clockOf says the clock time, and Tomorrow past midnight", () => {
    const noon = new Date(2030, 0, 10, 12, 0).getTime() / 1000;
    assert.equal(Logic.clockOf(noon + 3600 * 2 + 300, noon), "14:05");
    assert.equal(Logic.clockOf(new Date(2030, 0, 11, 9, 30).getTime() / 1000, noon), "Tomorrow 09:30");
    const justAfterMidnight = new Date(2030, 0, 11, 0, 0, 10).getTime() / 1000;
    assert.equal(Logic.clockOf(new Date(2030, 0, 10, 23, 59, 40).getTime() / 1000, justAfterMidnight), "23:59");
});

const CONFIG = 'name = "box"\nhub_url = "http://198.51.100.7:8000/"\nhub_token = "not-a-real-token"\n';

test("the address and token come from the config, and local.env wins the address", () => {
    assert.deepEqual(plain(Logic.endpoint(CONFIG, "")), { url: "http://198.51.100.7:8000/v1/reminders", token: "not-a-real-token" });
    assert.equal(Logic.endpoint(CONFIG, 'OTHER=1\nDIABLO_HUB_URL="https://hub.example.com/"\n').url, "https://hub.example.com/v1/reminders");
    assert.equal(Logic.endpoint(CONFIG, "DIABLO_HUB_URL=\n").url, "http://198.51.100.7:8000/v1/reminders");
    assert.equal(Logic.endpoint(CONFIG.replace(/"/g, "'"), "").token, "not-a-real-token");
});

test("nested lists above the keys and escaped quotes read as TOML says", () => {
    assert.equal(Logic.endpoint(`boxes = [\n  ["a", "b"],\n  ["c"]\n]\n${CONFIG}`, "").token, "not-a-real-token");
    assert.equal(Logic.endpoint(CONFIG.replace("not-a-real-token", 'a\\"b\\\\c\\u0041'), "").token, 'a"b\\cA');
    assert.equal(Logic.endpoint(`[[old]]\n${CONFIG}`, ""), null);
});

test("no address, no token or keys under another table means not set up", () => {
    assert.equal(Logic.endpoint("", ""), null);
    assert.equal(Logic.endpoint('hub_url = "http://198.51.100.7"', ""), null);
    assert.equal(Logic.endpoint(`[old]\n${CONFIG}`, ""), null);
    assert.equal(Logic.endpoint('hub_url = "file:///etc/hosts"\nhub_token = "x"', ""), null);
});

test("polls every 30 s and backs off on failure", () => {
    assert.equal(Logic.nextPoll(0), 30000);
    assert.equal(Logic.nextPoll(1), 30000);
    assert.equal(Logic.nextPoll(2), 60000);
    assert.equal(Logic.nextPoll(9), 300000);
});
