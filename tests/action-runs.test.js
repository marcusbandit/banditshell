import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/action-runs.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, String, Array, JSON, Object, isFinite };
    vm.createContext(ctx);
    vm.runInContext(src, ctx);
    return ctx;
}

const Logic = loadLogic();
const plain = v => JSON.parse(JSON.stringify(v));
const T0 = Date.parse("2026-01-10T12:00:00Z") / 1000;
const iso = s => new Date((T0 + s) * 1000).toISOString();
const job = (name, start, end, conclusion = "success") => ({ name, conclusion, started: iso(start), completed: iso(end) });

const HISTORY = [
    [job("gate", 0, 20), job("linux / build", 20, 2420), job("windows / build", 20, 1220), job("publish", 2420, 2480, "skipped")],
    [job("gate", 0, 30), job("linux / build", 30, 2730), job("windows / build", 30, 930)],
    [job("gate", 0, 10), job("linux / build", 10, 60), job("windows / build", 10, 1210), job("publish", 1210, 1270)],
    [job("gate", 0, 20), job("linux / build", 20, 2620), job("windows / build", 20, 1020, "failure")]
];

test("medians are per job name over successful jobs only", () => {
    const m = plain(Logic.medians(HISTORY));
    assert.equal(m.gate, 20);
    assert.equal(m["linux / build"], 2500);
    assert.equal(m["windows / build"], 1200);
    assert.equal(m.publish, 60);
});

test("a caller job waiting to expand borrows the longest of its reusable jobs", () => {
    const m = Logic.medians(HISTORY);
    assert.equal(Logic.expected("linux", m), 2500);
    assert.equal(Logic.expected("lin", m), 0);
});

const TABLE = { gate: 20, "linux / build": 2400, "windows / build": 1200, publish: 60 };

test("a running job takes the larger of its step floor and its time share, capped below done", () => {
    const now = T0 + 600;
    const byTime = Logic.job({ name: "a", status: "in_progress", started: iso(0), steps: 10, done: 1 }, 1200, now);
    assert.equal(byTime.progress, 0.5);
    const bySteps = Logic.job({ name: "a", status: "in_progress", started: iso(0), steps: 10, done: 8 }, 1200, now);
    assert.equal(bySteps.progress, 0.8);
    const late = Logic.job({ name: "a", status: "in_progress", started: iso(0), steps: 4, done: 4 }, 300, now);
    assert.equal(late.progress, 0.99);
    assert.equal(late.finish, now);
});

test("the run follows its slowest job and its time left counts the jobs still to start", () => {
    const now = T0 + 1220;
    const jobs = [
        { name: "gate", status: "completed", conclusion: "success", started: iso(0), completed: iso(20), steps: 3, done: 3 },
        { name: "windows / build", status: "in_progress", started: iso(20), steps: 10, done: 9 },
        { name: "linux / build", status: "in_progress", started: iso(20), steps: 20, done: 4 },
        { name: "publish", status: "queued", steps: 0, done: 0 }
    ];
    const e = plain(Logic.estimate(jobs, TABLE, T0, now));
    assert.equal(e.job, "linux / build");
    assert.equal(e.progress, 0.5);
    assert.equal(e.remaining, 1200 + 60);
});

test("without history the bar is the step floor and the time is unknown", () => {
    const jobs = [{ name: "build", status: "in_progress", started: iso(0), steps: 4, done: 1 }];
    const e = plain(Logic.estimate(jobs, null, T0, T0 + 100));
    assert.deepEqual(e, { progress: 0.25, remaining: -1, job: "build" });
    assert.equal(Logic.left({ state: "running", remaining: e.remaining }), "running");
});

test("a run between jobs waits on the longest job to come", () => {
    const jobs = [
        { name: "gate", status: "completed", conclusion: "success", started: iso(0), completed: iso(20) },
        { name: "linux", status: "queued" },
        { name: "windows", status: "queued" }
    ];
    const e = plain(Logic.estimate(jobs, TABLE, T0, T0 + 30));
    assert.equal(e.job, "linux");
    assert.equal(e.remaining, 2400);
});

const run = (id, status, extra) => Object.assign({ id, repo: "example/app", name: "CI", workflow: 7, branch: "main", pr: 0, status, conclusion: null, created: iso(0), started: iso(0), updated: iso(0) }, extra);

test("step names drop the action's ref and the Run prefix", () => {
    assert.equal(Logic.stepName("Run example/cache-action@v3"), "example/cache-action");
    assert.equal(Logic.stepName("Post Run example/setup@0a1b2c"), "Post example/setup");
    assert.equal(Logic.stepName("Run the tests"), "Run the tests");
    assert.equal(Logic.stepName(null), "");
});

test("a headline keeps the first line, lifts a trailing PR number, and drops a repeat of the workflow", () => {
    assert.deepEqual(plain(Logic.headline("Faster seeking (#88)\n\nbody", "Nightly")), { text: "Faster seeking", change: 88 });
    assert.deepEqual(plain(Logic.headline("Automerge", "Automerge")), { text: "", change: 0 });
    assert.deepEqual(plain(Logic.headline("Fix #3 in the parser", "CI")), { text: "Fix #3 in the parser", change: 0 });
});

test("lanes run finished, then running fullest first, then waiting, without skipped jobs", () => {
    const now = T0 + 1220;
    const jobs = [
        { name: "publish", status: "queued", steps: 0, done: 0 },
        { name: "linux / build", status: "in_progress", started: iso(20), steps: 20, done: 4, step: "Run example/cache-action@v3" },
        { name: "windows / build", status: "in_progress", started: iso(20), steps: 10, done: 9, step: "Bundle" },
        { name: "android / apk", status: "completed", conclusion: "failure", started: iso(20), completed: iso(400), steps: 8, done: 8 },
        { name: "gate", status: "completed", conclusion: "success", started: iso(0), completed: iso(20), steps: 3, done: 3 },
        { name: "phone", status: "completed", conclusion: "skipped", steps: 0, done: 0 }
    ];
    const l = plain(Logic.lanes(jobs, TABLE, now));
    assert.deepEqual(l.map(x => [x.name, x.state]), [["gate", "done"], ["android / apk", "failed"], ["windows / build", "running"], ["linux / build", "running"], ["publish", "waiting"]]);
    assert.deepEqual(l[3], { name: "linux / build", state: "running", progress: 0.5, step: "example/cache-action", at: 5, of: 20, left: 1200 });
    assert.equal(l[2].left, 0);
    assert.deepEqual(plain(Logic.busy(l)).map(x => x.name), ["linux / build", "windows / build"]);
});

test("a lane reads its time left, or its step count when no history says", () => {
    assert.equal(Logic.soon({ left: 20, at: 1, of: 9 }), "1 min");
    assert.equal(Logic.soon({ left: 1500, at: 1, of: 9 }), "25 min");
    assert.equal(Logic.soon({ left: 4500 }), "1 h 15 min");
    assert.equal(Logic.soon({ left: -1, at: 3, of: 9 }), "3/9");
    assert.equal(Logic.soon({ left: -1, at: 0, of: 0 }), "");
});

function snapshot(runs, jobs) {
    return Logic.parse(JSON.stringify({ repos: [runs], jobs: jobs ?? {} }));
}

test("rows run oldest first, name the PR or branch, and show queued runs empty", () => {
    const s = snapshot([
        run(2, "queued", { started: iso(50), pr: 12 }),
        run(1, "in_progress", { name: "Nightly" })
    ], { 1: [{ name: "linux / build", status: "in_progress", started: iso(0), steps: 10, done: 2 }] });
    const tables = { "example/app#7": { at: T0, jobs: TABLE } };
    const rows = plain(Logic.rows(s, tables, {}, T0 + 1200));
    assert.deepEqual(rows.map(r => [r.id, r.workflow, r.where, r.state]), [["1", "Nightly", "main", "running"], ["2", "CI", "#12", "queued"]]);
    assert.equal(rows[0].repo, "app");
    assert.equal(rows[0].progress, 0.5);
    assert.equal(rows[0].remaining, 1200);
    assert.equal(Logic.left(rows[0]), "20 min left");
    assert.equal(Logic.left(rows[1]), "queued");
});

test("a finished run lingers only when it was seen running, then goes", () => {
    const s = snapshot([
        run(1, "completed", { conclusion: "success", updated: iso(100) }),
        run(2, "completed", { conclusion: "failure", workflow: 8, updated: iso(100) }),
        run(3, "completed", { conclusion: "success", updated: iso(100) })
    ]);
    const seen = { 1: T0, 2: T0 };
    assert.deepEqual(plain(Logic.rows(s, {}, seen, T0 + 160).map(r => [r.id, r.state, r.progress])), [["1", "success", 1], ["2", "failure", 1]]);
    assert.equal(Logic.rows(s, {}, seen, T0 + 100 + 121).length, 0);
});

test("a workflow shows one finished run, its newest, and none once a newer one runs", () => {
    const done = (id, start, extra) => run(id, "completed", Object.assign({ name: "Automerge", workflow: 9, conclusion: "success", started: iso(start), updated: iso(start + 20) }, extra));
    const seen = { 1: T0, 2: T0, 3: T0, 4: T0, 5: T0 };
    const quiet = snapshot([done(1, 10), done(2, 30), done(3, 20), done(4, 25, { workflow: 8, name: "Labels" })]);
    assert.deepEqual(plain(Logic.rows(quiet, {}, seen, T0 + 60).map(r => r.id)), ["4", "2"]);
    const busy = snapshot([done(1, 10), done(2, 30), run(5, "in_progress", { name: "Automerge", workflow: 9, started: iso(40) })]);
    assert.deepEqual(plain(Logic.rows(busy, {}, seen, T0 + 60).map(r => [r.id, r.state])), [["5", "running"]]);
    const older = snapshot([done(2, 30), run(5, "in_progress", { name: "Automerge", workflow: 9, started: iso(5) })]);
    assert.deepEqual(plain(Logic.rows(older, {}, seen, T0 + 60).map(r => r.id)), ["5", "2"]);
});

test("remember keeps active runs and forgets old ones", () => {
    const s = snapshot([run(5, "in_progress"), run(6, "completed", { conclusion: "success" })]);
    assert.deepEqual(plain(Logic.remember({ 9: T0 - 4000, 8: T0 - 10 }, s, T0)), { 8: T0 - 10, 5: T0 });
});

test("history is asked once per workflow until it goes stale", () => {
    const s = snapshot([run(1, "in_progress"), run(2, "in_progress"), run(3, "queued", { workflow: 9 })]);
    assert.deepEqual(plain(Logic.wanted(s, {}, {}, T0)), [{ key: "example/app#7", repo: "example/app", workflow: 7 }]);
    assert.equal(Logic.wanted(s, { "example/app#7": { at: T0 - 60, jobs: {} } }, {}, T0).length, 0);
    assert.equal(Logic.wanted(s, { "example/app#7": { at: T0 - 13 * 3600, jobs: {} } }, {}, T0).length, 1);
    assert.equal(Logic.wanted(s, {}, { "example/app#7": T0 - 60 }, T0).length, 0);
});

test("time left reads in minutes and hours", () => {
    const at = remaining => Logic.left({ state: "running", remaining });
    assert.equal(at(20), "almost done");
    assert.equal(at(90), "2 min left");
    assert.equal(at(3600), "1 h left");
    assert.equal(at(4500), "1 h 15 min left");
    assert.equal(Logic.left({ state: "failure" }), "failed");
});

test("repo lists keep only owner/name pairs, once each", () => {
    assert.deepEqual(plain(Logic.repoList("example/app\nexample/App\n\nbad name\n$(x)/y\nexample/site.io")), ["example/app", "example/site.io"]);
    assert.deepEqual(plain(Logic.repoList(["example/a", "--jq", "example/b"])), ["example/a", "example/b"]);
});

test("parsers refuse anything that is not the script's reply", () => {
    assert.equal(Logic.parse("<html>"), null);
    assert.equal(Logic.parse("{}"), null);
    assert.equal(Logic.parseHistory(JSON.stringify({ repo: "a b", workflow: 1, runs: [] })), null);
    assert.equal(Logic.parseHistory(JSON.stringify({ repo: "example/App", workflow: 3, runs: HISTORY })).key, "example/app#3");
});

test("polls every 30 s while a run is going, each minute while a finished one shows, a few minutes when idle, and backs off on failure", () => {
    assert.equal(Logic.nextPoll(2, 0, 1), 30000);
    assert.equal(Logic.nextPoll(2, 0, 0), 60000);
    assert.equal(Logic.nextPoll(0, 0, 0), 180000);
    assert.equal(Logic.nextPoll(0, 2, 0), 120000);
    assert.equal(Logic.nextPoll(0, 9, 0), 600000);
});

test("the fixture reads as the widget shows it", () => {
    const f = JSON.parse(fs.readFileSync(path.resolve("tests/fixtures/action-runs.json"), "utf8"));
    const rows = plain(Logic.rows(Logic.parse(JSON.stringify(f.reply)), f.tables, f.seen, Logic.epoch(f.now)));
    assert.deepEqual(rows.map(r => [r.repo, r.where, Logic.left(r), r.job, r.title, r.change]), [
        ["player", "main", "16 min left", "linux / build", "Faster seeking in long episodes", "#88"],
        ["mobile", "main", "5 min left", "apk", "Bigger tap targets on the player", "#31"],
        ["kit", "main", "running", "test", "Split the parser into its own module", ""],
        ["api", "#7", "failed", "", "Retry uploads that time out", ""],
        ["site", "#42", "1 min left", "test", "Dark mode for the reader", ""],
        ["docs", "main", "done", "", "", ""],
        ["tool", "main", "queued", "", "", ""],
        ["mobile", "#9", "queued", "", "Quieter lint output", ""]
    ]);
    const nightly = JSON.parse(rows[0].lanes);
    assert.deepEqual(nightly.map(l => [l.name, l.state, l.step]), [
        ["gate", "done", ""],
        ["android / apk", "done", ""],
        ["windows / build", "running", "example/cache-action"],
        ["linux / build", "running", "Test the core"],
        ["record", "waiting", ""],
        ["publish", "waiting", ""]
    ]);
    assert.deepEqual(JSON.parse(rows[0].lines).map(l => l.name), ["linux / build", "windows / build"]);
    assert.equal(rows[3].lanes, "[]");
});
