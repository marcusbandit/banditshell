import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/reminders.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, String, Array, JSON, Object, isFinite };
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
    const got = plain(Logic.parse(JSON.stringify([
        { id: 3, text: "Tea\n now", kind: "remind", next_due_utc: iso(60) },
        { id: 4, text: "Run it", kind: "task", next_due_utc: iso(120) },
        { id: 5, text: "Broken", next_due_utc: "soon" },
        null
    ])));
    assert.deepEqual(got, [
        { key: `3@${T0 + 60}`, text: "Tea now", kind: "remind", due: T0 + 60 },
        { key: `4@${T0 + 120}`, text: "Run it", kind: "task", due: T0 + 120 }
    ]);
});

test("parse refuses text that is not a list", () => {
    assert.equal(Logic.parse("{}"), null);
    assert.equal(Logic.parse("nope"), null);
    assert.equal(Logic.parse(""), null);
});

test("a reminder the service dropped at its due time stays as due for a minute", () => {
    const kept = [row(1, -10), row(2, 300)];
    assert.deepEqual(plain(Logic.merge(kept, [row(2, 300)], T0)).map(r => r.key), [row(1, -10).key, row(2, 300).key]);
    assert.deepEqual(plain(Logic.merge(kept, [row(2, 300)], T0 + 55)).map(r => r.key), [row(2, 300).key]);
});

test("a reminder dropped before its due time is gone at once", () => {
    assert.deepEqual(plain(Logic.merge([row(1, 120)], [], T0)), []);
});

test("a daily reminder that moved to tomorrow keeps today's row as due", () => {
    const got = plain(Logic.merge([row(6, -5)], [row(6, 86395)], T0)).map(r => r.key);
    assert.deepEqual(got, [row(6, -5).key, row(6, 86395).key]);
});

test("shown keeps the next twelve hours and the last minute, soonest first", () => {
    const rows = [row(1, -61), row(2, -30), row(3, 600), row(4, 12 * 3600), row(5, 12 * 3600 + 1)];
    assert.deepEqual(plain(Logic.shown(rows, T0)).map(r => r.key), [row(2, -30).key, row(3, 600).key, row(4, 12 * 3600).key]);
});

test("countdown reads mm:ss under an hour and h:mm above", () => {
    assert.equal(Logic.countdown(0), "Due");
    assert.equal(Logic.countdown(-4), "Due");
    assert.equal(Logic.countdown(0.2), "00:01");
    assert.equal(Logic.countdown(65), "01:05");
    assert.equal(Logic.countdown(3599), "59:59");
    assert.equal(Logic.countdown(3600), "1:00");
    assert.equal(Logic.countdown(3 * 3600 + 7 * 60 + 59), "3:07");
});

test("clockOf says the clock time, and Tomorrow past midnight", () => {
    const noon = new Date(2030, 0, 10, 12, 0).getTime() / 1000;
    assert.equal(Logic.clockOf(noon + 3600 * 2 + 300, noon), "14:05");
    assert.equal(Logic.clockOf(new Date(2030, 0, 11, 9, 30).getTime() / 1000, noon), "Tomorrow 09:30");
    const justAfterMidnight = new Date(2030, 0, 11, 0, 0, 10).getTime() / 1000;
    assert.equal(Logic.clockOf(new Date(2030, 0, 10, 23, 59, 40).getTime() / 1000, justAfterMidnight), "23:59");
});

test("polls every 30 s and backs off on failure", () => {
    assert.equal(Logic.nextPoll(0), 30000);
    assert.equal(Logic.nextPoll(1), 30000);
    assert.equal(Logic.nextPoll(2), 60000);
    assert.equal(Logic.nextPoll(9), 300000);
});
