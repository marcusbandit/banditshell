const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawn, spawnSync } = require("node:child_process");

const ENGINE = path.resolve(__dirname, "../scripts/widget-edits.py");
const FACE = "modules/face.js";
const numbered = Array.from({ length: 30 }, (_, i) => `line ${i + 1}`);
const face = changes => numbered.map((line, i) => changes[i + 1] ?? line).join("\n") + "\n";

const GH = `#!/usr/bin/env node
const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const args = process.argv.slice(2);
const store = process.env.GH_STORE;
const state = JSON.parse(fs.readFileSync(store, "utf8"));
const git = (...rest) => execFileSync("git", ["--git-dir", state.origin, "-c", "user.name=gh", "-c", "user.email=gh@example.com", ...rest], { encoding: "utf8" }).trim();
const after = flag => args[args.indexOf(flag) + 1];
const save = () => fs.writeFileSync(store, JSON.stringify(state));
if (args[0] === "api") console.log(state.push);
else if (args[1] === "create") {
    state.pulls.push({ head: after("--head"), title: after("--title"), state: "OPEN" });
    save();
    console.log("https://github.com/you/shell/pull/" + state.pulls.length);
} else {
    const pull = state.pulls[args[2] - 1];
    if (args[1] === "merge" && pull.state === "OPEN") {
        const tree = git("merge-tree", "--write-tree", "main", pull.head);
        pull.merged = git("commit-tree", tree, "-p", "main", "-m", after("--subject") + "\\n\\n" + after("--body"));
        git("update-ref", "refs/heads/main", pull.merged);
        pull.state = "MERGED";
        save();
    } else if (args[1] === "view") console.log(JSON.stringify({ state: pull.state, mergeable: "MERGEABLE", mergeCommit: { oid: pull.merged } }));
    else if (args[1] === "checks") console.log("[]");
}
`;

const RUNS = `
import sqlite3, sys, json, os
path, thread, run, status, said = sys.argv[1:]
os.makedirs(os.path.dirname(path), exist_ok=True)
db = sqlite3.connect(path)
db.executescript("""
create table if not exists orchestration_v2_projection_threads(thread_id, payload_json, deleted_at);
create table if not exists orchestration_v2_projection_runs(thread_id, run_id, status, ordinal, requested_at, completed_at);
create table if not exists orchestration_v2_projection_runtime_requests(thread_id, runtime_request_id, kind, payload_json, status, created_at);
create table if not exists orchestration_v2_projection_messages(thread_id, run_id, payload_json, search_text, role, created_at);
""")
db.execute("insert into orchestration_v2_projection_threads values(?, '{}', null)", (thread,))
db.execute("insert into orchestration_v2_projection_runs values(?, ?, ?, (select count(*) from orchestration_v2_projection_runs), null, null)", (thread, run, status))
db.execute("insert into orchestration_v2_projection_messages values(?, ?, ?, '', 'assistant', (select count(*) from orchestration_v2_projection_messages))", (thread, run, json.dumps({"text": said})))
db.commit()
`;

function makeWorld(t, push = true) {
    const root = fs.mkdtempSync(path.join(os.tmpdir(), "widget-edits-"));
    const bin = path.join(root, "fakebin");
    const origin = path.join(root, "origin.git");
    const main = path.join(root, "shell");
    const gh = path.join(root, "gh.json");
    const env = Object.assign({}, process.env, {
        HOME: root,
        PATH: `${bin}:${process.env.PATH}`,
        XDG_STATE_HOME: path.join(root, "state"),
        XDG_CONFIG_HOME: path.join(root, "config"),
        BANDITSHELL_WIDGET_EDITS: "",
        BANDITSHELL_WIDGET_SPAWN: "0",
        BANDITSHELL_WIDGET_TICK: "0.05",
        GH_STORE: gh,
        GIT_CONFIG_GLOBAL: "/dev/null"
    });
    const world = { root, env, origin, main, children: [], calls: path.join(root, "calls") };
    fs.mkdirSync(bin);
    fs.writeFileSync(gh, JSON.stringify({ origin, push, pulls: [] }));
    const stub = (name, body) => fs.writeFileSync(path.join(bin, name), body, { mode: 0o755 });
    stub("gh", GH);
    stub("qs", "#!/bin/sh\nexit 0\n");
    stub("loginctl", "#!/bin/sh\nexit 0\n");
    stub("notify-send", `#!/bin/sh\necho "notify $*" >>"${world.calls}"\n`);
    stub("t3", `#!/bin/sh\necho "t3 $*" >>"${world.calls}"\ncat >>"${world.calls}"\necho '{"threadId":"fresh"}'\n`);
    git(root, "init", "-q", "--bare", "-b", "main", origin);
    git(root, "init", "-q", "-b", "main", main);
    git(main, "config", "user.name", "you");
    git(main, "config", "user.email", "you@example.com");
    git(main, "remote", "add", "origin", origin);
    write(main, FACE, face({}));
    write(main, "modules/other.js", "other\n");
    write(main, "docs/whats-new.json", '{\n  "entries": [\n    {\n      "id": "first"\n    }\n  ]\n}\n');
    write(main, "scripts/qml-compile-check.sh", '! grep -rq BROKEN "$1/modules"\n');
    git(main, "add", "-A");
    git(main, "commit", "-qm", "start");
    git(main, "push", "-q", "origin", "main");
    t.after(() => {
        for (const child of world.children)
            child.kill("SIGKILL");
        fs.rmSync(root, { recursive: true, force: true });
    });
    return world;

    function git(...args) {
        return gitIn(env, ...args);
    }
}

function gitIn(env, dir, ...args) {
    const got = spawnSync("git", ["-C", dir, ...args], { encoding: "utf8", env });
    assert.strictEqual(got.status, 0, got.stderr);
    return got.stdout.trim();
}

function write(dir, file, text) {
    fs.mkdirSync(path.dirname(path.join(dir, file)), { recursive: true });
    fs.writeFileSync(path.join(dir, file), text);
}

const read = (dir, file) => fs.readFileSync(path.join(dir, file), "utf8");
const onMain = (world, file) => gitIn(world.env, world.origin, "show", `main:${file}`) + "\n";
const calls = world => fs.existsSync(world.calls) ? fs.readFileSync(world.calls, "utf8") : "";

function engine(world, args, input = "") {
    const got = spawnSync("python3", ["-B", ENGINE, ...args], { encoding: "utf8", env: world.env, input });
    assert.strictEqual(got.status, 0, got.stderr);
    return got.stdout;
}

function liveWorktree(world, branch, from = "main") {
    const dir = path.join(world.root, branch);
    gitIn(world.env, world.main, "worktree", "add", "-q", "-b", branch, dir, from);
    fs.mkdirSync(path.join(world.root, "state/banditshell"), { recursive: true });
    fs.writeFileSync(path.join(world.root, "state/banditshell/live"), `${dir}\n`);
    return dir;
}

function beginEdit(world, live, key) {
    const opened = JSON.parse(engine(world, ["begin"], JSON.stringify({ live, key, label: key, mode: "widget", feedback: "do it" })));
    engine(world, ["attach", opened.id, `thread-${key}`]);
    const child = spawn("python3", ["-B", ENGINE, "follow", opened.id], { env: world.env, stdio: ["ignore", "pipe", "pipe"] });
    let said = "";
    child.stdout.on("data", data => said += data);
    child.stderr.on("data", data => said += data);
    world.children.push(child);
    return Object.assign(opened, {
        said: () => said,
        state: () => JSON.parse(read(world.root, `state/banditshell/widget-edits/edits/${opened.id}/edit.json`)),
        ends: (run, status = "completed", text = "The face is bigger now") => {
            const got = spawnSync("python3", ["-c", RUNS, path.join(world.root, ".t3/userdata/statev2.sqlite"), `thread-${key}`, run, status, text], { encoding: "utf8" });
            assert.strictEqual(got.status, 0, got.stderr);
        }
    });
}

async function until(what, edit, check) {
    for (let i = 0; i < 400; i++) {
        try {
            if (check())
                return;
        } catch (e) {}
        await new Promise(done => setTimeout(done, 50));
    }
    assert.fail(`never: ${what}\n${edit.said()}`);
}

test("an edit shows on the live branch at once and lands alone, next to someone else's uncommitted work", async t => {
    const world = makeWorld(t);
    const live = liveWorktree(world, "feature");
    write(live, FACE, face({ 2: "half done by another thread" }));
    write(live, "modules/other.js", "also half done\n");
    const edit = beginEdit(world, live, "clock");
    write(edit.dir, FACE, face({ 20: "edited" }));
    write(edit.dir, "modules/new.js", "new\n");
    await until("live", edit, () => read(live, FACE).includes("edited") && fs.existsSync(path.join(live, "modules/new.js")));
    assert.strictEqual(read(live, FACE), face({ 2: "half done by another thread", 20: "edited" }));
    assert.strictEqual(onMain(world, FACE), face({}));
    edit.ends("run-1");
    await until("landed", edit, () => edit.state().stage === "landed");
    assert.strictEqual(onMain(world, FACE), face({ 20: "edited" }));
    assert.strictEqual(onMain(world, "modules/other.js"), "other\n");
    assert.strictEqual(onMain(world, "modules/new.js"), "new\n");
    const entry = JSON.parse(onMain(world, "docs/whats-new.json")).entries[0];
    assert.deepStrictEqual(entry.changes, [{ type: "ui", severity: "minor", text: "The face is bigger now" }]);
    assert.match(gitIn(world.env, world.origin, "log", "-1", "--format=%B", "main"), new RegExp(`Widget-Edit: ${edit.id}`));
    assert.strictEqual(read(live, FACE), face({ 2: "half done by another thread", 20: "edited" }));
    assert.deepStrictEqual(engine(world, ["own", live]).trim().split("\n"), ["modules/face.js", "modules/other.js"]);

    write(edit.dir, FACE, face({}));
    edit.ends("run-2", "completed", "The face is back to its old size");
    await until("the follow-up landed", edit, () => onMain(world, FACE) === face({}));
    await until("the follow-up live", edit, () => read(live, FACE) === face({ 2: "half done by another thread" }));
});

test("two edits at once both land on a main that moved meanwhile", async t => {
    const world = makeWorld(t);
    const live = liveWorktree(world, "feature");
    const one = beginEdit(world, live, "clock");
    const two = beginEdit(world, live, "weather");
    write(world.main, FACE, face({ 1: "main moved" }));
    gitIn(world.env, world.main, "commit", "-qam", "move");
    gitIn(world.env, world.main, "push", "-q", "origin", "main");
    write(one.dir, FACE, face({ 10: "one" }));
    write(two.dir, FACE, face({ 20: "two" }));
    one.ends("run-a");
    two.ends("run-b");
    await until("one landed", one, () => one.state().stage === "landed");
    await until("two landed", two, () => two.state().stage === "landed");
    assert.strictEqual(onMain(world, FACE), face({ 1: "main moved", 10: "one", 20: "two" }));
    assert.strictEqual(read(live, FACE), face({ 10: "one", 20: "two" }));
    assert.strictEqual(JSON.parse(onMain(world, "docs/whats-new.json")).entries.length, 3);
});

test("an edit that conflicts with main stays live and is repaired in its own thread before it lands", async t => {
    const world = makeWorld(t);
    const live = liveWorktree(world, "feature");
    const edit = beginEdit(world, live, "clock");
    write(world.main, FACE, face({ 20: "main's" }));
    gitIn(world.env, world.main, "commit", "-qam", "clash");
    gitIn(world.env, world.main, "push", "-q", "origin", "main");
    write(edit.dir, FACE, face({ 20: "edited" }));
    edit.ends("run-1");
    await until("asked for a repair", edit, () => calls(world).includes("t3 thread send --json thread-clock -") && calls(world).includes("conflicts with it in modules/face.js"));
    assert.match(read(edit.dir, FACE), /^<{7} /m);
    assert.strictEqual(read(live, FACE), face({ 20: "edited" }));
    assert.strictEqual(onMain(world, FACE), face({ 20: "main's" }));
    write(edit.dir, FACE, face({ 20: "main's, edited" }));
    edit.ends("run-2");
    await until("landed", edit, () => edit.state().stage === "landed");
    assert.strictEqual(onMain(world, FACE), face({ 20: "main's, edited" }));
    assert.strictEqual(read(live, FACE), face({ 20: "main's, edited" }));
    assert.doesNotMatch(calls(world), /notify/);
});

test("a save that does not load never reaches the desktop or main, and two failed repairs tell the owner", async t => {
    const world = makeWorld(t);
    const live = liveWorktree(world, "feature");
    const edit = beginEdit(world, live, "clock");
    write(edit.dir, FACE, face({ 20: "good" }));
    await until("live", edit, () => read(live, FACE).includes("good"));
    write(edit.dir, FACE, face({ 20: "BROKEN" }));
    edit.ends("run-1");
    await until("first repair", edit, () => calls(world).includes("t3 thread send"));
    assert.doesNotMatch(calls(world), /notify/);
    edit.ends("run-2");
    await until("second repair", edit, () => /t3 thread start .*Finish the clock widget edit/.test(calls(world)));
    const { thread } = edit.state();
    assert.strictEqual(thread, "fresh");
    const got = spawnSync("python3", ["-c", RUNS, path.join(world.root, ".t3/userdata/statev2.sqlite"), "fresh", "run-3", "failed", ""], { encoding: "utf8" });
    assert.strictEqual(got.status, 0, got.stderr);
    await until("told", edit, () => calls(world).includes("notify") && edit.state().stage === "stuck");
    assert.strictEqual(read(live, FACE), face({ 20: "good" }));
    assert.strictEqual(onMain(world, FACE), face({}));
});

test("edits follow the shell to an older branch and leave a branch as they found it", async t => {
    const world = makeWorld(t);
    const live = liveWorktree(world, "feature");
    const edit = beginEdit(world, live, "clock");
    write(edit.dir, FACE, face({ 20: "landed" }));
    edit.ends("run-1");
    await until("landed", edit, () => edit.state().stage === "landed");
    const pending = beginEdit(world, live, "weather");
    write(pending.dir, FACE, face({ 10: "pending", 20: "landed" }));
    await until("pending live", pending, () => read(live, FACE).includes("pending"));
    const older = liveWorktree(world, "older");
    write(older, FACE, face({ 2: "on the older branch" }));
    gitIn(world.env, older, "commit", "-qam", "older");
    engine(world, ["sync", older]);
    assert.strictEqual(read(older, FACE), face({ 2: "on the older branch", 10: "pending", 20: "landed" }));
    assert.strictEqual(engine(world, ["own", older]), "");
    engine(world, ["drop", live]);
    assert.strictEqual(gitIn(world.env, live, "status", "--porcelain"), "");
    gitIn(world.env, world.main, "pull", "-q", "origin", "main");
    engine(world, ["sync", world.main]);
    assert.strictEqual(read(world.main, FACE), face({ 10: "pending", 20: "landed" }));
});

test("without push access the edit stays on the desktop and nothing is pushed", async t => {
    const world = makeWorld(t, false);
    const edit = beginEdit(world, world.main, "clock");
    write(edit.dir, FACE, face({ 20: "mine" }));
    edit.ends("run-1");
    await until("kept", edit, () => edit.state().stage === "kept");
    assert.strictEqual(read(world.main, FACE), face({ 20: "mine" }));
    assert.deepStrictEqual(gitIn(world.env, world.origin, "branch", "--format=%(refname:short)").split("\n"), ["main"]);
});

test("a cancelled edit leaves the desktop as it was", async t => {
    const world = makeWorld(t);
    const edit = beginEdit(world, world.main, "clock");
    write(edit.dir, FACE, face({ 20: "never mind" }));
    await until("live", edit, () => read(world.main, FACE).includes("never mind"));
    edit.ends("run-1", "cancelled");
    await until("gone", edit, () => !fs.existsSync(edit.dir) && read(world.main, FACE) === face({}));
    assert.strictEqual(gitIn(world.env, world.main, "status", "--porcelain"), "");
});
