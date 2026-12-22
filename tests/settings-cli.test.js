const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");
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
    const state = directory("app");
    fs.mkdirSync(path.join(home, "run"));
    fs.writeFileSync(path.join(bin, "qs"), `#!/bin/sh
case "$1" in
list)
    [ -f "$WORLD/pid" ] && kill -0 "$(cat "$WORLD/pid")" 2>/dev/null &&
        printf 'Instance abc:\\n  Process ID: %s\\n  Config path: %s/settings.qml\\n' "$(cat "$WORLD/pid")" "$ROOT_DIR"
    exit 0 ;;
-p)
    echo "start $BANDITSHELL_SETTINGS_AT" >>"$WORLD/starts"
    sleep 0.3
    echo $$ >"$WORLD/pid"
    exec sleep 60 ;;
ipc)
    shift 5
    echo "$*" >>"$WORLD/calls"
    case "$1" in
    close) kill "$(cat "$WORLD/pid")" ;;
    status) echo "open=true page=sound" ;;
    open) [ "$2" != nowhere ] && echo open || echo "no such page: $2" ;;
    asked) echo open ;;
    esac ;;
esac
`, { mode: 0o755 });
    const env = { PATH: `${bin}:/usr/bin:/bin`, HOME: home, LANG: "C.UTF-8", XDG_RUNTIME_DIR: path.join(home, "run"), WORLD: state, ROOT_DIR: ROOT, NO_COLOR: "1" };
    const world = {
        read: name => { try { return fs.readFileSync(path.join(state, name), "utf8"); } catch { return ""; } },
        run: (...args) => new Promise(done => {
            const child = spawn("bash", [CLI, ...args], { env, cwd: ROOT });
            let out = "";
            child.stdout.on("data", part => out += part);
            child.on("exit", code => done({ code, out }));
        })
    };
    worlds.push(world);
    return world;
}

test("opening starts the app at the page, and opening again reaches the same one", async () => {
    const world = makeWorld();
    assert.strictEqual((await world.run("settings", "open", "sound")).code, 0);
    assert.strictEqual((await world.run("panel", "settings", "open", "launcher")).code, 0);
    assert.strictEqual(world.read("starts"), "start sound\n");
    assert.match(world.read("calls"), /open launcher/);
});

test("two opens at once start one app", async () => {
    const world = makeWorld();
    const got = await Promise.all([world.run("settings", "open"), world.run("settings", "open")]);
    assert.deepStrictEqual(got.map(g => g.code), [0, 0]);
    assert.strictEqual(world.read("starts").split("\n").length, 2);
});

test("a page nobody knows fails", async () => {
    const world = makeWorld();
    await world.run("settings", "open");
    assert.strictEqual((await world.run("settings", "open", "nowhere")).code, 1);
});

test("restart replaces the app, close ends it, and status then says closed", async () => {
    const world = makeWorld();
    await world.run("settings", "open");
    const first = world.read("pid");
    assert.strictEqual((await world.run("settings", "restart")).code, 0);
    assert.notStrictEqual(world.read("pid"), first);
    assert.strictEqual((await world.run("settings", "close")).code, 0);
    assert.match((await world.run("settings", "status")).out, /^open=false/);
});
