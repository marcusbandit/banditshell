import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import vm from "node:vm";
import { spawnSync } from "node:child_process";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/build-queue-threads.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, String, Array, JSON, Object, isFinite };
    vm.createContext(ctx);
    vm.runInContext(src, ctx);
    return ctx;
}

const Logic = loadLogic();
const plain = v => JSON.parse(JSON.stringify(v));
const at = s => new Date(s * 1000).toISOString();

const FOUND = {
    host: "box-a",
    threads: [
        { title: "Own worktree thread", worktree: "/work/.t3/worktrees/app/1a2b", root: "/work/app", updated: at(500), running: false, child: false, project: "p-app" },
        { title: "Older main thread", worktree: "", root: "/work/app", updated: at(100), running: false, child: false },
        { title: "Busy main thread", worktree: "", root: "/work/app", updated: at(950), running: true, child: false },
        { title: "Recent main thread", worktree: "", root: "/work/app", updated: at(990), running: false, child: false },
        { title: "A child", worktree: "", root: "/work/app", updated: at(999), running: false, child: true },
        { title: "Idle site thread", worktree: "", root: "/work/site", updated: at(10), running: false, child: false },
        { title: "Home thread", worktree: "", root: "/work", updated: at(999), running: true, child: false }
    ],
    agents: [
        { native: "abc123", title: "Agent task", parent: "Busy main thread", project: "p-app" },
        { native: "def456", title: "", parent: "Parent of an untitled agent" }
    ],
    projects: [
        { id: "p-app", title: "Example App", root: "/work/app", favicon: "/work/app/icon.png", icon: null },
        { id: "p-site", title: "Example Site", root: "/work/site", favicon: "", icon: { kind: "lucide", name: "rss", color: "Orange" } },
        { id: "p-tool", title: "Example Tool", root: "/work/other/tool", favicon: "", icon: { kind: "emoji", emoji: "x" } }
    ]
};

const found = Logic.parse(JSON.stringify(FOUND));

test("a job in a thread's own worktree takes that thread's name, from any folder inside it", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/.t3/worktrees/app/1a2b", slug: "1a2b", queued: 900 }), "Own worktree thread");
    assert.equal(Logic.pick(found, { checkout: "/work/.t3/worktrees/app/1a2b/site/", slug: "1a2b", queued: 900 }), "Own worktree thread");
});

test("an agent worktree takes the agent's thread, or its parent when the agent has no title", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/app/.claude/worktrees/agent-abc123", slug: "agent-abc123", queued: 900 }), "Agent task");
    assert.equal(Logic.pick(found, { checkout: "/work/app/.claude/worktrees/agent-def456", slug: "agent-def456", queued: 900 }), "Parent of an untitled agent");
});

test("an unknown agent or named worktree falls back to the repo's running thread", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/app/.claude/worktrees/agent-zzz999", slug: "agent-zzz999", queued: 900 }), "Busy main thread");
    assert.equal(Logic.pick(found, { checkout: "/work/app/.claude/worktrees/tidy-up", slug: "tidy-up", queued: 900 }), "Busy main thread");
});

test("the main checkout prefers a running thread, then one active since the job queued", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/app", slug: "app", queued: 900 }), "Busy main thread");
    const quiet = Logic.parse(JSON.stringify(Object.assign({}, FOUND, { threads: FOUND.threads.filter(t => !t.running) })));
    assert.equal(Logic.pick(quiet, { checkout: "/work/app", slug: "app", queued: 900 }), "Recent main thread");
    assert.equal(Logic.pick(quiet, { checkout: "/work/app", slug: "app", queued: 5000 }), "");
});

test("a checkout nobody worked in lately keeps its old label", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/site", slug: "site", queued: 900 }), "");
});

test("the walk stops at the repo, so a thread in a parent folder never claims it", () => {
    assert.equal(Logic.pick(found, { checkout: "/work/other/tool", slug: "tool", queued: 900 }), "");
    assert.equal(Logic.pick(found, { checkout: "/work/other/tool", slug: "", queued: 900 }), "");
});

test("a job carries its project's icon, from the thread's project or the folder it ran in", () => {
    assert.deepEqual(plain(Logic.describe(found, { checkout: "/work/.t3/worktrees/app/1a2b", slug: "1a2b", queued: 900 })),
        { thread: "Own worktree thread", project: "Example App", icon: "/work/app/icon.png", glyph: "", tint: "" });
    assert.deepEqual(plain(Logic.describe(found, { checkout: "/work/site", slug: "site", queued: 900 })),
        { thread: "", project: "Example Site", icon: "", glyph: "", tint: "yellow" });
    assert.deepEqual(plain(Logic.describe(found, { checkout: "/work/other/tool/sub", slug: "tool", queued: 900 })),
        { thread: "", project: "Example Tool", icon: "", glyph: "x", tint: "" });
    assert.deepEqual(plain(Logic.describe(found, { checkout: "/work/none", slug: "none", queued: 900 })),
        { thread: "", project: "", icon: "", glyph: "", tint: "" });
    assert.equal(Logic.describe(null, { checkout: "/work/app" }).project, "");
});

test("a job that names its thread takes that thread and its project", () => {
    const named = Logic.parse(JSON.stringify(Object.assign({}, FOUND, {
        threads: FOUND.threads.concat([
            { id: "t-9", title: "Named thread", worktree: "", root: "/work/site", updated: at(1), running: false, child: false, project: "p-app" },
            { id: "t-8", title: "Loose thread", worktree: "", root: "/work/.t3/scratch", updated: at(1), running: false, child: false, project: "p-none" }
        ]),
        projects: FOUND.projects.concat([{ id: "p-none", title: "No project", root: "/work/.t3/scratch", favicon: "", icon: { kind: "lucide", name: "x", color: "gray" } }])
    })));
    const own = Logic.describe(named, { checkout: "/work/elsewhere", slug: "elsewhere", threadId: "t-9", queued: 900 });
    assert.deepEqual([own.thread, own.icon], ["Named thread", "/work/app/icon.png"]);
    const loose = Logic.describe(named, { checkout: "/work/app", slug: "app", threadId: "t-8", queued: 900 });
    assert.deepEqual([loose.thread, loose.project], ["Loose thread", "Example App"]);
    const elsewhere = Logic.describe(named, { checkout: "/work/site", slug: "site", threadId: "t-9", queued: 900 });
    assert.deepEqual([elsewhere.thread, elsewhere.project], ["Named thread", "Example Site"]);
    const agent = Logic.describe(named, { checkout: "/work/app/.claude/worktrees/agent-abc123", slug: "agent-abc123", threadId: "t-9", queued: 900 });
    assert.equal(agent.thread, "Agent task");
});

test("a worktree or copy finds its project by its main checkout, then by its name", () => {
    const more = Logic.parse(JSON.stringify(Object.assign({}, FOUND, {
        folders: [
            { path: "/wt/odd", home: "/work/app", icon: "" },
            { path: "/repos/app-store", home: "/repos/app-store", icon: "/repos/app-store/icon.svg" },
            { path: "/copy/thing", home: "", icon: "/copy/thing/icon.svg" }
        ]
    })));
    const icon = (checkout, slug) => Logic.describe(more, { checkout, slug, queued: 900 }).icon;
    assert.equal(icon("/wt/odd", "odd"), "/work/app/icon.png");
    assert.equal(icon("/wt/app-new-look", "app-new-look"), "/work/app/icon.png");
    assert.equal(icon("/wt/apple", "apple"), "");
    assert.equal(icon("/repos/app-store", "app-store"), "/repos/app-store/icon.svg");
    assert.equal(icon("/copy/thing", "thing"), "/copy/thing/icon.svg");
});

test("a T3 colour name becomes one of the theme's hues", () => {
    assert.equal(Logic.hue("sky"), "cyan");
    assert.equal(Logic.hue("Fuchsia"), "magenta");
    assert.equal(Logic.hue("gray"), "");
    assert.equal(Logic.hue(undefined), "");
});

test("lookups ask for each level up to the repo once, and every agent id", () => {
    const l = plain(Logic.lookups([
        { checkout: "/work/app/.claude/worktrees/agent-abc123/sub", slug: "agent-abc123", queued: 900 },
        { checkout: "/work/app", slug: "app", queued: 700 },
        { checkout: "relative/path", slug: "path", threadId: "t-9", queued: 0 }
    ]));
    assert.deepEqual(l.threads, ["t-9"]);
    assert.deepEqual(l.paths, ["/work/app/.claude/worktrees/agent-abc123/sub", "/work/app/.claude/worktrees/agent-abc123", "/work/app"]);
    assert.deepEqual(l.agents, ["abc123"]);
    assert.equal(l.since, at(700 - 120));
});

test("the lookup key changes with the jobs, not with their order", () => {
    const a = { id: "1", checkout: "/work/app", slug: "app" };
    const b = { id: "2", checkout: "/work/app", slug: "app" };
    assert.equal(Logic.key([a, b]), Logic.key([b, a]));
    assert.notEqual(Logic.key([a]), Logic.key([a, b]));
    assert.equal(Logic.key([]), "");
});

test("names are only trusted from the box that runs the queue", () => {
    assert.equal(Logic.sameHost(found, "box-a"), true);
    assert.equal(Logic.sameHost(found, "box-b"), false);
    assert.equal(Logic.sameHost(null, "box-a"), false);
    assert.equal(Logic.parse("nope"), null);
    assert.equal(Logic.parse("{}"), null);
});

const SCHEMA = `
CREATE TABLE projection_projects (project_id TEXT PRIMARY KEY, title TEXT NOT NULL, workspace_root TEXT NOT NULL, favicon_path TEXT,
    project_icon_json TEXT, deleted_at TEXT);
CREATE TABLE orchestration_v2_projection_threads (thread_id TEXT PRIMARY KEY, project_id TEXT NOT NULL, title TEXT NOT NULL,
    updated_at TEXT NOT NULL, archived_at TEXT, deleted_at TEXT, payload_json TEXT NOT NULL);
CREATE TABLE orchestration_v2_projection_runs (run_id TEXT PRIMARY KEY, thread_id TEXT NOT NULL, status TEXT NOT NULL);
CREATE TABLE orchestration_v2_projection_subagents (subagent_id TEXT PRIMARY KEY, thread_id TEXT NOT NULL, child_thread_id TEXT, payload_json TEXT NOT NULL);
INSERT INTO projection_projects VALUES ('p1', 'Example App', '/work/app', NULL, '{"kind":"lucide","name":"rss","color":"sky"}', NULL),
    ('p2', 'Missing Icon', '/work/wt', '/work/nowhere/icon.png', NULL, NULL),
    ('p3', 'Gone', '/work/gone', NULL, NULL, '2030-01-01');
INSERT INTO orchestration_v2_projection_threads VALUES
    ('t1', 'p1', 'Main thread', '2030-01-01T00:00:00.000Z', NULL, NULL, '{"worktreePath":null}'),
    ('t2', 'p1', 'Worktree thread', '2020-01-01T00:00:00.000Z', NULL, NULL, '{"worktreePath":"/work/wt/one"}'),
    ('t3', 'p1', 'Old main thread', '2020-01-01T00:00:00.000Z', NULL, NULL, '{"worktreePath":null}'),
    ('t4', 'p1', 'Deleted thread', '2030-01-01T00:00:00.000Z', NULL, '2030-01-02', '{"worktreePath":"/work/wt/one"}'),
    ('t5', 'p1', 'Agent child', '2030-01-01T00:00:00.000Z', NULL, NULL, '{"lineage":{"relationshipToParent":"subagent"}}'),
    ('t6', 'p1', 'Old but running', '2020-01-01T00:00:00.000Z', NULL, NULL, '{}');
INSERT INTO orchestration_v2_projection_runs VALUES ('r1', 't6', 'running'), ('r2', 't3', 'completed');
INSERT INTO orchestration_v2_projection_subagents VALUES ('s1', 't1', 't5', '{"nativeTaskRef":{"nativeId":"abc123"}}');
`;

const hasSqlite = spawnSync("python3", ["-I", "-c", "import sqlite3"]).status === 0;

test("the reader script finds threads and agents in a T3 database without changing it", { skip: !hasSqlite }, () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "bq-threads-"));
    try {
        const dir = path.join(home, ".t3", "userdata");
        fs.mkdirSync(dir, { recursive: true });
        const db = path.join(dir, "statev2.sqlite");
        const made = spawnSync("python3", ["-I", "-c", "import sqlite3, sys; c = sqlite3.connect(sys.argv[1]); c.executescript(sys.argv[2]); c.commit()", db, SCHEMA]);
        assert.equal(made.status, 0, String(made.stderr));
        const before = fs.readFileSync(db);
        const ask = { paths: ["/work/wt/one", "/work/app", "/work/wt", "/work/gone"], agents: ["abc123"], since: "2025-01-01T00:00:00.000Z" };
        const run = spawnSync("python3", ["-I", path.resolve("scripts/build-queue-threads.py"), JSON.stringify(ask)], {
            encoding: "utf8",
            env: { PATH: process.env.PATH, HOME: home },
            timeout: 20000
        });
        assert.equal(run.status, 0, run.stderr);
        const out = Logic.parse(run.stdout);
        assert.ok(out.host);
        assert.deepEqual(plain(out.threads.map(t => t.title).sort()), ["Agent child", "Main thread", "Old but running", "Worktree thread"]);
        assert.equal(plain(out.threads.find(t => t.title === "Old but running")).running, true);
        assert.equal(plain(out.threads.find(t => t.title === "Agent child")).child, true);
        assert.deepEqual(plain(out.agents), [{ native: "abc123", title: "Agent child", project: "p1" }]);
        assert.deepEqual(plain(out.projects.map(p => [p.title, p.icon, p.tint]).sort()), [["Example App", "", "cyan"], ["Missing Icon", "", ""]]);
        assert.equal(Logic.describe(out, { checkout: "/work/wt/one", slug: "one", queued: 0 }).project, "Example App");
        assert.deepEqual(fs.readFileSync(db), before);
        assert.equal(Logic.pick(out, { checkout: "/work/wt/one", slug: "one", queued: 0 }), "Worktree thread");
    } finally {
        fs.rmSync(home, { recursive: true, force: true });
    }
});

test("the reader script finds the icon file in a copy and in a worktree's main checkout", { skip: !hasSqlite }, () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "bq-icons-"));
    const put = (file, text) => {
        fs.mkdirSync(path.dirname(path.join(home, file)), { recursive: true });
        fs.writeFileSync(path.join(home, file), text);
    };
    try {
        put("tool-copy/.github/assets/tool.svg", "");
        put("tool-copy/.idea/icon.svg", "");
        put("site/public/favicon.svg", "");
        put("wt/.git", `gitdir: ${home}/site/.git/worktrees/wt\n`);
        put("plain/readme.md", "");
        const ask = { paths: ["tool-copy", "wt", "plain", "missing"].map(p => path.join(home, p)), agents: [], threads: [] };
        const run = spawnSync("python3", ["-I", path.resolve("scripts/build-queue-threads.py"), JSON.stringify(ask)], {
            encoding: "utf8",
            env: { PATH: process.env.PATH, HOME: home },
            timeout: 20000
        });
        assert.equal(run.status, 0, run.stderr);
        assert.deepEqual(plain(Logic.parse(run.stdout).folders), [
            { path: `${home}/tool-copy`, home: "", icon: `${home}/tool-copy/.github/assets/tool.svg` },
            { path: `${home}/wt`, home: `${home}/site`, icon: `${home}/site/public/favicon.svg` }
        ]);
    } finally {
        fs.rmSync(home, { recursive: true, force: true });
    }
});

test("the reader script answers with nothing when T3 is not installed", { skip: !hasSqlite }, () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "bq-threads-"));
    try {
        const run = spawnSync("python3", ["-I", path.resolve("scripts/build-queue-threads.py"), '{"paths":["/work/app"],"agents":[]}'], {
            encoding: "utf8",
            env: { PATH: process.env.PATH, HOME: home },
            timeout: 20000
        });
        assert.equal(run.status, 0, run.stderr);
        assert.deepEqual(plain(Logic.parse(run.stdout).threads), []);
        assert.equal(fs.existsSync(path.join(home, ".t3")), false);
    } finally {
        fs.rmSync(home, { recursive: true, force: true });
    }
});
