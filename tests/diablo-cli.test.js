const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { spawn, execFileSync } = require("node:child_process");
const { ROOT, CLI, cleanup, directory } = require("./fixtures/cli-stubs.js");

const worlds = [];
test.after(() => {
    for (const world of worlds)
        try { process.kill(+world.read("pid")); } catch {}
    cleanup();
});

function makeWorld() {
    const home = directory("home");
    const bin = directory("bin");
    const state = directory("window");
    fs.mkdirSync(path.join(home, "run"));
    fs.writeFileSync(path.join(bin, "qs"), `#!/bin/sh
case "$1" in
list)
    [ -f "$WORLD/pid" ] && kill -0 "$(cat "$WORLD/pid")" 2>/dev/null &&
        printf 'Instance abc:\\n  Process ID: %s\\n  Config path: %s/diablo.qml\\n' "$(cat "$WORLD/pid")" "$ROOT_DIR"
    exit 0 ;;
-p)
    echo start >>"$WORLD/starts"
    env >"$WORLD/env"
    ls -l /proc/self/fd >"$WORLD/fds"
    sleep 0.3
    echo open=true >"$WORLD/shown"
    echo $$ >"$WORLD/pid"
    exec sleep 60 ;;
ipc)
    shift 5
    echo "$*" >>"$WORLD/calls"
    case "$1" in
    open)
        echo open=true >"$WORLD/shown"
        [ -z "$2" ] || { stat -c %a "$2" >"$WORLD/mode"; cat "$2" >"$WORLD/handed"; } ;;
    close)
        echo open=false >"$WORLD/shown"
        [ -f "$WORLD/busy" ] || kill "$(cat "$WORLD/pid")" ;;
    status) cat "$WORLD/shown" ;;
    esac ;;
esac
`, { mode: 0o755 });
    const env = { PATH: `${bin}:/usr/bin:/bin`, HOME: home, LANG: "C.UTF-8", XDG_RUNTIME_DIR: path.join(home, "run"), WORLD: state, ROOT_DIR: ROOT, NO_COLOR: "1" };
    const world = {
        home,
        read: name => { try { return fs.readFileSync(path.join(state, name), "utf8"); } catch { return ""; } },
        mark: name => fs.writeFileSync(path.join(state, name), ""),
        run: (args, input = "") => new Promise(done => {
            const child = spawn("bash", [CLI, "diablo", ...args], { env, cwd: ROOT });
            let err = "";
            child.stderr.on("data", part => err += part);
            child.stdin.end(input);
            child.on("exit", code => done({ code, err }));
        })
    };
    worlds.push(world);
    return world;
}

test("a draft reaches the window through a private file that is gone afterwards, never an argument or the environment", async () => {
    const world = makeWorld();
    const parcel = JSON.stringify({ draft: `alder "secret" ${"x".repeat(200000)}` });
    const got = await world.run(["open", "-"], parcel);
    assert.strictEqual(got.code, 0, got.err);
    assert.strictEqual(world.read("handed"), parcel);
    assert.strictEqual(world.read("mode").trim(), "600");
    assert.doesNotMatch(world.read("calls") + world.read("env"), /alder/);
    assert.deepStrictEqual(fs.readdirSync(path.join(world.home, "run/banditshell")).filter(f => f.startsWith("diablo-handoff")), []);
    assert.doesNotMatch(world.read("fds"), /diablo\.lock/);
});

test("words on the command line become the draft", async () => {
    const world = makeWorld();
    assert.strictEqual((await world.run(["open", "buy", "\"milk\""])).code, 0);
    assert.deepStrictEqual(JSON.parse(world.read("handed")), { draft: "buy \"milk\"" });
});

test("two opens at once start one window", async () => {
    const world = makeWorld();
    const got = await Promise.all([world.run(["open"]), world.run(["open"])]);
    assert.deepStrictEqual(got.map(g => g.code), [0, 0]);
    assert.strictEqual(world.read("starts"), "start\n");
});

test("toggle hides a window that is still answering instead of killing it, and shows it again", async () => {
    const world = makeWorld();
    await world.run(["open"]);
    world.mark("busy");
    assert.strictEqual((await world.run(["toggle"])).code, 0);
    assert.strictEqual(world.read("shown"), "open=false\n");
    execFileSync("kill", ["-0", world.read("pid").trim()]);
    assert.strictEqual((await world.run(["toggle"])).code, 0);
    assert.strictEqual(world.read("shown"), "open=true\n");
    assert.strictEqual(world.read("starts"), "start\n");
});

test("restart ends a window that will not leave and starts a new one", async () => {
    const world = makeWorld();
    await world.run(["open"]);
    world.mark("busy");
    const got = await world.run(["restart"]);
    assert.strictEqual(got.code, 0, got.err);
    assert.strictEqual(world.read("starts"), "start\nstart\n");
});
