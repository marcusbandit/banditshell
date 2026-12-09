const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const CLI = fs.readFileSync(path.join(__dirname, "../cli/banditshell"), "utf8");
const HELPERS = CLI.match(/^HELPERS=\(.*\)$/m)[0];
const fn = name => CLI.match(new RegExp(`^${name}\\(\\) \\{\\n[\\s\\S]*?\\n\\}$`, "m"))[0];

function current({ built, pipewire, unbuilt = false }) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "helpers-"));
    const bin = path.join(dir, "stub");
    fs.mkdirSync(path.join(dir, "bin"));
    fs.mkdirSync(path.join(dir, "src"));
    fs.mkdirSync(bin);
    fs.writeFileSync(path.join(bin, "pkg-config"), `#!/bin/sh\nexit ${pipewire ? 0 : 1}\n`, { mode: 0o755 });
    for (const helper of HELPERS.slice(9, -1).split(" ")) {
        fs.writeFileSync(path.join(dir, "src", `${helper}.c`), "");
        if (built.includes(helper))
            fs.writeFileSync(path.join(dir, "bin", helper), "", { mode: 0o755 });
    }
    if (unbuilt)
        fs.writeFileSync(path.join(dir, "bin", ".bs-sound-unbuilt"), "");
    const script = `${HELPERS}\nSHELL_DIR=${dir}\n${fn("helper_buildable")}\n${fn("sound_helper_wanted")}\n${fn("helpers_current")}\nhelpers_current`;
    const run = spawnSync("bash", ["-c", script], { env: { ...process.env, PATH: `${bin}:${process.env.PATH}` } });
    fs.rmSync(dir, { recursive: true, force: true });
    return run.status === 0;
}

const others = ["bs-pty", "bs-ls", "bs-gamma", "bs-nothp"];

test("a missing sound helper is stale where PipeWire headers can build it", () => {
    assert.strictEqual(current({ built: others, pipewire: true }), false);
});

test("a missing sound helper is fine where it cannot be built", () => {
    assert.strictEqual(current({ built: others, pipewire: false }), true);
});

test("every helper built is current", () => {
    assert.strictEqual(current({ built: [...others, "bs-sound"], pipewire: true }), true);
});

test("a sound helper that failed to compile is not rebuilt on every start", () => {
    assert.strictEqual(current({ built: others, pipewire: true, unbuilt: true }), true);
});
