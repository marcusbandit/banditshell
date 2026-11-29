const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { execFileSync, spawn, spawnSync } = require("node:child_process");

const ROOT = path.resolve(__dirname, "..");
const cc = ["cc", "gcc", "clang"].find(name => spawnSync(name, ["--version"]).status === 0);

const FAKE_TMUX = `#!/bin/sh
d=$(dirname "$0")
if [ $# -eq 0 ]; then
    tty > "$d/tty"
    while :; do printf '.'; sleep 0.1; done
fi
echo "$1" >> "$d/calls"
t=$(cat "$d/tty" 2>/dev/null)
case "$1" in
list-clients)
    case "$3" in
    *session_id*) printf '%s\\t$1\\t0\\t1\\t1\\n' "$t" ;;
    *) printf '%s\\t/tmp\\tfakesh\\n' "$t" ;;
    esac ;;
list-panes) echo fakesh ;;
list-windows) printf '@1\\tfakesh\\t1\\n' ;;
esac
exit 0
`;

const wait = ms => new Promise(done => setTimeout(done, ms));

test.describe("the terminal helper under tmux", {skip: cc ? false : "no C compiler"}, () => {
    let scratch = "";
    let calls = "";
    let pty = null;

    const asked = () => fs.existsSync(calls) ? fs.readFileSync(calls, "utf8").split("\n").filter(Boolean) : [];
    const forget = () => fs.rmSync(calls, {force: true});

    test.before(async () => {
        scratch = fs.mkdtempSync(path.join(os.tmpdir(), "bs-pty-"));
        calls = path.join(scratch, "calls");
        const helper = path.join(scratch, "bs-pty");
        execFileSync(cc, ["-O2", "-o", helper, path.join(ROOT, "src/bs-pty.c"), "-lutil"]);
        fs.writeFileSync(path.join(scratch, "tmux"), FAKE_TMUX, {mode: 0o755});
        fs.writeFileSync(path.join(scratch, "fakesh"), `#!/bin/sh\nexec "${scratch}/tmux"\n`, {mode: 0o755});
        pty = spawn(helper, ["80", "24"], {
            env: {PATH: `${scratch}:${process.env.PATH}`, SHELL: path.join(scratch, "fakesh"), HOME: scratch},
            stdio: ["pipe", "pipe", "ignore"]
        });
        pty.stdout.resume();
        for (let tries = 0; tries < 100 && !asked().includes("rename-session"); tries++)
            await wait(100);
    });

    test.after(async () => {
        if (pty && pty.exitCode === null) {
            const gone = new Promise(done => pty.once("exit", done));
            pty.stdin.write("q\n");
            await Promise.race([gone, wait(2000)]);
            pty.kill("SIGKILL");
        }
        if (scratch)
            fs.rmSync(scratch, {recursive: true, force: true});
    });

    test.it("adopts the tmux session it started in", () => {
        assert.ok(asked().includes("rename-session"));
    });

    test.it("backs off while tmux only redraws its own screen", async () => {
        await wait(3000);
        forget();
        await wait(3000);
        assert.ok(asked().length <= 4, `asked tmux ${asked().length} times`);
    });

    test.it("asks tmux nothing while the terminal is hidden", async () => {
        pty.stdin.write("p 1\n");
        await wait(100);
        forget();
        pty.stdin.write(`i ${Buffer.from("ls\n").toString("base64")}\n`);
        await wait(1200);
        assert.deepStrictEqual(asked(), []);
    });

    test.it("looks again soon after it is shown", async () => {
        pty.stdin.write("p 0\n");
        for (let tries = 0; tries < 30 && !asked().includes("list-clients"); tries++)
            await wait(100);
        assert.ok(asked().includes("list-clients"));
    });
});
