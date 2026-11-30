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
        { id: "10", state: "building", branch: "feat/7-example", slug: "app-feat-7", repo: "app", checkout: "/work/app-feat-7", queued: 880, cmd: "RUST_LOG=warn /opt/tools/bin/cargo test -p app-core", current: "app-core", pr: { number: 42, title: "Example" }, where: "box-a", progress: 0.25, start_at: 900, done_at: 1300, guessed: false },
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

test("parse measures time left and start from the server clock", () => {
    const [building, next] = plain(Logic.parse(JSON.stringify(STATUS)).rows);
    assert.deepEqual(building, {
        id: "10", building: true, title: "feat/7-example", thread: "", repo: "app", branch: "feat/7-example", checkout: "/work/app-feat-7",
        slug: "app-feat-7", queued: 880, task: "cargo test -p app-core", crate: "app-core", pr: 42, box: "box-a", progress: 0.25,
        remaining: 300, startsIn: 0, place: 0, guessed: false
    });
    assert.equal(next.title, "app-main");
    assert.equal(next.box, "box-a");
    assert.equal(next.startsIn, 300);
    assert.equal(next.progress, 0);
    assert.equal(next.place, 1);
    assert.equal(next.crate, "");
});

test("task drops env settings and long program paths but keeps a short script path", () => {
    assert.equal(Logic.task("env CARGO_TERM_COLOR=never cargo build --release"), "cargo build --release");
    assert.equal(Logic.task("/opt/venv/bin/python -m pytest tests -q"), "python -m pytest tests -q");
    assert.equal(Logic.task(".venv/bin/python -m pytest"), "python -m pytest");
    assert.equal(Logic.task("scripts/build.sh :app:test"), "scripts/build.sh :app:test");
    assert.equal(Logic.task("  "), "");
});

test("a row is named by its thread, and the branch moves into the meta line", () => {
    const base = { building: true, title: "feat/7-example", thread: "", repo: "app", branch: "feat/7-example", task: "cargo test", crate: "app-core", pr: 42, box: "box-a", remaining: 300, startsIn: 0, place: 0 };
    assert.equal(Logic.name(base), "feat/7-example");
    assert.equal(Logic.meta(base), "app  ·  box-a  ·  #42");
    const named = Object.assign({}, base, { thread: "Faster startup" });
    assert.equal(Logic.name(named), "Faster startup");
    assert.equal(Logic.meta(named), "app  ·  box-a  ·  #42  ·  feat/7-example");
    assert.equal(Logic.doing(named), "cargo test  ·  compiling app-core");
    assert.equal(Logic.doing(Object.assign({}, named, { task: "cargo test -p app-core" })), "cargo test -p app-core");
    const waiting = Object.assign({}, named, { building: false, crate: "", place: 2, startsIn: 300 });
    assert.equal(Logic.meta(waiting), "2nd in line  ·  app  ·  box-a  ·  #42  ·  feat/7-example  ·  cargo test");
});

test("left says time left while building and when a waiting job starts", () => {
    assert.equal(Logic.left({ building: true, remaining: 300 }), "5m left");
    assert.equal(Logic.left({ building: true, remaining: 20 }), "almost done");
    assert.equal(Logic.left({ building: true, remaining: -1 }), "building");
    assert.equal(Logic.left({ building: false, startsIn: 140 }), "in 2m");
    assert.equal(Logic.left({ building: false, startsIn: 0 }), "next");
});

test("ordinal reads like a place in line", () => {
    assert.deepEqual([1, 2, 3, 4, 11, 12, 13, 21, 22, 101].map(n => Logic.ordinal(n)), ["1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st", "22nd", "101st"]);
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
