import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/build-queue.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, String, Array, JSON, Object, isFinite };
    vm.createContext(ctx);
    vm.runInContext(src, ctx);
    return ctx;
}

const Logic = loadLogic();
const plain = v => JSON.parse(JSON.stringify(v));

const STATUS = {
    now: 1000,
    drained: 1900,
    jobs: [
        { id: "12", state: "waiting", branch: "feat/2-example-two", slug: "app-feat-2", pr: null, where: "", likely_on: "box-b", place: 2, start_at: 1400, done_at: 1900, guessed: true },
        { id: "10", state: "building", branch: "feat/7-example", slug: "app-feat-7", repo: "app", checkout: "/work/app-feat-7", queued: 880, started: 900, pr: { number: 42, title: "Example" }, where: "box-a", progress: 0.25, start_at: 900, done_at: 1300, guessed: false },
        { id: "11", state: "waiting", branch: "", slug: "app-main", pr: null, where: "", likely_on: "box-a", place: 1, start_at: 1300, done_at: 1400 },
        { id: "13", state: "held", branch: "fix/9-held", place: 3 }
    ]
};

test("parse puts building first, then waiting in queue order, and drops other states", () => {
    const q = Logic.parse(JSON.stringify(STATUS));
    assert.deepEqual(plain(q.rows.map(r => r.id)), ["10", "11", "12"]);
    assert.equal(q.building, 1);
    assert.equal(q.waiting, 2);
    assert.equal(q.emptyIn, 900);
});

test("parse measures time left, time running and time waiting from the server clock", () => {
    const [building, next] = plain(Logic.parse(JSON.stringify(STATUS)).rows);
    assert.deepEqual(building, {
        id: "10", building: true, title: "feat/7-example", thread: "", project: "", icon: "", glyph: "", tint: "", repo: "app",
        checkout: "/work/app-feat-7", slug: "app-feat-7", threadId: "", queued: 880, progress: 0.25, elapsed: 100, remaining: 300, guessed: false
    });
    assert.equal(next.title, "app-main");
    assert.equal(next.remaining, 400);
    assert.equal(next.progress, 0);
    assert.equal(next.elapsed, -1);
});

test("a row is named by its thread, with its project and how long it has run beside it", () => {
    const base = { building: true, title: "feat/7-example", thread: "", project: "", repo: "app", slug: "app-feat-7", elapsed: 240, remaining: 300 };
    assert.equal(Logic.name(base), "feat/7-example");
    assert.equal(Logic.meta(base), "app  ·  running 4m");
    const named = Object.assign({}, base, { thread: "Faster startup", project: "Example App" });
    assert.equal(Logic.name(named), "Faster startup");
    assert.equal(Logic.meta(named), "Example App  ·  running 4m");
    assert.equal(Logic.meta(Object.assign({}, named, { building: false, elapsed: 90 })), "Example App  ·  waiting 2m");
    assert.equal(Logic.meta(Object.assign({}, named, { elapsed: -1 })), "Example App");
});

test("left says time left while building and when a waiting job should be done", () => {
    assert.equal(Logic.left({ building: true, remaining: 300 }), "5m left");
    assert.equal(Logic.left({ building: true, remaining: 20 }), "almost done");
    assert.equal(Logic.left({ building: true, remaining: -1 }), "building");
    assert.equal(Logic.left({ building: false, remaining: 540 }), "done in 9m");
    assert.equal(Logic.left({ building: false, remaining: -1 }), "waiting");
    assert.equal(Logic.drained(1620), "Queue empty in 27m");
    assert.equal(Logic.drained(0), "");
});

test("a resting row names the app, falling back to the repo and then the branch", () => {
    assert.equal(Logic.label({ thread: "Faster startup", project: "Example App", repo: "app", title: "feat/7-example" }), "Example App");
    assert.equal(Logic.label({ thread: "Faster startup", project: "", repo: "app", title: "feat/7-example" }), "app");
    assert.equal(Logic.label({ thread: "", project: "", repo: "", slug: "", title: "feat/7-example" }), "feat/7-example");
});

test("the plain mark is the project's first letter, and icon paths become file urls", () => {
    assert.equal(Logic.initial({ project: "example app", title: "x" }), "E");
    assert.equal(Logic.initial({ project: "", repo: ".dotfiles", title: "x" }), "D");
    assert.equal(Logic.initial({ project: "", repo: "", slug: "", title: "" }), "");
    assert.equal(Logic.fileUrl("/work/my app/icon #1.png"), "file:///work/my%20app/icon%20%231.png");
    assert.equal(Logic.fileUrl("relative.png"), "");
    assert.equal(Logic.fileUrl(""), "");
});

test("parse refuses anything that is not a status reply", () => {
    assert.equal(Logic.parse("<html>"), null);
    assert.equal(Logic.parse("{}"), null);
    assert.equal(Logic.parse(""), null);
    assert.equal(Logic.parse(JSON.stringify({ now: 1, jobs: [] })).emptyIn, 0);
});

test("endpoint prefers the configured address and builds one from the tailnet ip", () => {
    assert.equal(Logic.endpoint("", "198.51.100.7\n", 8797), "http://198.51.100.7:8797/status");
    assert.equal(Logic.endpoint("198.51.100.9:9000/status", "198.51.100.7", 8797), "http://198.51.100.9:9000/status");
    assert.equal(Logic.endpoint("https://queue.example.com/status", "", 8797), "https://queue.example.com/status");
    assert.equal(Logic.endpoint("198.51.100.9:9000", "", 8797), "http://198.51.100.9:9000/status");
    assert.equal(Logic.endpoint("", "", 8797), "");
    assert.equal(Logic.endpoint("", "not running", 8797), "");
});

test("duration rounds to what a glance needs", () => {
    assert.equal(Logic.duration(0.2), "1s");
    assert.equal(Logic.duration(45), "45s");
    assert.equal(Logic.duration(59.6), "1m");
    assert.equal(Logic.duration(299), "5m");
    assert.equal(Logic.duration(3600), "1h");
    assert.equal(Logic.duration(3900), "1h 5m");
    assert.equal(Logic.duration(-1), "");
});

function play(oldIds, newIds) {
    const list = oldIds.slice();
    for (const s of Logic.steps(oldIds, newIds)) {
        if (s.op === "remove")
            list.splice(s.at, 1);
        else if (s.op === "insert")
            list.splice(s.at, 0, s.id);
        else
            list.splice(s.to, 0, list.splice(s.from, 1)[0]);
    }
    return list;
}

test("steps turn the old rows into the new ones without touching kept rows", () => {
    assert.deepEqual(play(["a", "b", "c"], ["b", "c", "d"]), ["b", "c", "d"]);
    assert.deepEqual(play(["a", "b", "c"], ["c", "a"]), ["c", "a"]);
    assert.deepEqual(play([], ["x", "y"]), ["x", "y"]);
    assert.deepEqual(play(["x", "y"], []), []);
    assert.equal(Logic.steps(["a", "b"], ["a", "b"]).length, 0);
});

test("polls fast with jobs, slow when empty, and backs off when nothing answers", () => {
    assert.equal(Logic.nextPoll(2, 0), 2000);
    assert.equal(Logic.nextPoll(0, 0), 15000);
    assert.equal(Logic.nextPoll(0, 1), 15000);
    assert.equal(Logic.nextPoll(0, 3), 60000);
    assert.equal(Logic.nextPoll(0, 9), 120000);
});
