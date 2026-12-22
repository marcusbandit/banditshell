const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = path.resolve(__dirname, "..");

function lib(file, names) {
    const src = fs.readFileSync(path.join(ROOT, file), "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Chords = lib("services/chords.js", ["sameChord", "legacyChord", "chordText", "hotkeyCommand"]);
const Search = lib("modules/launcher/search.js", ["suggestions", "fallbackRows", "contentRow", "ENGINES", "FALLBACKS", "isSecretish", "isText", "remembered", "looksLikeSecret"]);
const Aliases = lib("services/launcher-aliases.js", ["aliasTarget", "aliasesById", "aliasHolder", "withAlias"]);

test.describe("hotkey chords", () => {
    test.it("treats the same keys in another order as the same chord", () => {
        assert.ok(Chords.sameChord("SUPER + SHIFT + F", "shift+super+f"));
        assert.ok(!Chords.sameChord("SUPER + F", "SUPER + SHIFT + F"));
        assert.ok(!Chords.sameChord("", ""));
    });

    test.it("writes the legacy keyword form and a readable form", () => {
        assert.strictEqual(Chords.legacyChord("SUPER + SHIFT + F"), "SUPER SHIFT, F");
        assert.strictEqual(Chords.chordText("SUPER + ALT + F12"), "Super Alt F12");
        assert.strictEqual(Chords.chordText("CTRL + ALT + T"), "Ctrl Alt T");
    });

    test.it("quotes the row id so app names with spaces survive the shell", () => {
        assert.strictEqual(Chords.hotkeyCommand("command:lock"), "banditshell action launcher.run 'command:lock'");
        assert.strictEqual(Chords.hotkeyCommand("app:Bloons TD 6"), "banditshell action launcher.run 'app:Bloons TD 6'");
        const run = spawnSync("sh", ["-c", Chords.hotkeyCommand("app:it's").replace("banditshell action launcher.run", "printf %s")], { encoding: "utf8" });
        assert.strictEqual(run.stdout, "app:it's");
    });
});

test.describe("aliases", () => {
    const ff = { id: "app:firefox", label: "Firefox" };
    const gimp = { id: "app:gimp", label: "GIMP" };

    test.it("finds the row an alias points at, whatever the case and spacing", () => {
        const aliases = { ff, "lock it": { id: "command:lock", label: "Lock screen" } };
        assert.strictEqual(Aliases.aliasTarget(aliases, " FF "), "app:firefox");
        assert.strictEqual(Aliases.aliasTarget(aliases, "lock   it"), "command:lock");
        assert.strictEqual(Aliases.aliasTarget(aliases, "f"), "");
        assert.strictEqual(Aliases.aliasTarget(aliases, "constructor"), "");
    });

    test.it("gives each row one alias, and a reused alias moves to the new row", () => {
        const before = { ff, g: gimp };
        assert.deepStrictEqual(Aliases.withAlias(before, "app:firefox", "fx", "Firefox"), { g: gimp, fx: ff });
        assert.deepStrictEqual(Aliases.withAlias(before, "app:zen", "ff", "Zen"), { ff: { id: "app:zen", label: "Zen" }, g: gimp });
        assert.deepStrictEqual(Aliases.withAlias(before, "app:firefox", " ", "Firefox"), { g: gimp });
        assert.deepStrictEqual(Aliases.aliasesById(before), { "app:firefox": "ff", "app:gimp": "g" });
    });

    test.it("names the row that already owns an alias, and allows the owner to keep it", () => {
        const before = { ff, g: gimp };
        assert.strictEqual(Aliases.aliasHolder(before, " FF ", "app:zen"), "Firefox");
        assert.strictEqual(Aliases.aliasHolder(before, "ff", "app:firefox"), "");
        assert.strictEqual(Aliases.aliasHolder(before, "free", "app:zen"), "");
        assert.strictEqual(Aliases.aliasHolder(before, "", "app:zen"), "");
        assert.strictEqual(Aliases.aliasHolder(before, "ff", "app:zen", id => id !== "app:firefox"), "");
        assert.strictEqual(Aliases.aliasHolder(before, "ff", "app:zen", id => id === "app:firefox"), "Firefox");
        assert.strictEqual(Aliases.aliasHolder(before, "constructor", "app:zen"), "");
    });
});

test.describe("fallbacks", () => {
    test.it("lists the chosen ones in a fixed order with their search links", () => {
        const rows = Search.fallbackRows({ youtube: true, web: true }, "cat videos", "https://duckduckgo.com/?q=%s");
        assert.deepStrictEqual(rows.map(r => r.id), ["web", "youtube"]);
        assert.strictEqual(rows[0].url, "https://duckduckgo.com/?q=cat%20videos");
        assert.strictEqual(rows[1].url, "https://www.youtube.com/results?search_query=cat%20videos");
        assert.strictEqual(rows[1].label, "Search YouTube for “cat videos”");
    });

    test.it("keeps dollar signs in the typed words as they are", () => {
        const rows = Search.fallbackRows({ web: true }, "cost $& $' $`", "https://duckduckgo.com/?q=%s");
        assert.strictEqual(rows[0].label, "Search the web for “cost $& $' $`”");
    });

    test.it("runs the terminal one instead of opening a link", () => {
        const rows = Search.fallbackRows({ terminal: true }, "ls -la", "");
        assert.strictEqual(rows[0].url, "");
        assert.strictEqual(rows[0].label, "Run “ls -la” in a terminal");
    });

    test.it("every search engine template has a place for the words", () => {
        for (const [template] of Search.ENGINES)
            assert.ok(template.includes("%s"), template);
    });
});

test.describe("search inside files", () => {
    test.it("reads ripgrep's path, line and text", () => {
        assert.deepStrictEqual(Search.contentRow("/home/me/notes/todo.md:12:   buy   milk ", "/home/me"), {
            path: "/home/me/notes/todo.md",
            name: "todo.md",
            line: 12,
            text: "buy milk",
            where: "~/notes"
        });
    });

    test.it("keeps colons that belong to the matched text", () => {
        const row = Search.contentRow("/home/me/a.txt:3:time: 10:30", "/home/me");
        assert.strictEqual(row.text, "time: 10:30");
        assert.strictEqual(row.line, 3);
    });

    test.it("ignores lines that are not matches", () => {
        assert.strictEqual(Search.contentRow("", "/home/me"), null);
        assert.strictEqual(Search.contentRow("rg: some error", "/home/me"), null);
    });
});

const UNINSTALL = path.join(ROOT, "scripts/uninstall-app.sh");

function sandbox(tools, files) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "uninstall-app-"));
    const bin = path.join(dir, "bin");
    fs.mkdirSync(bin);
    for (const [name, body] of Object.entries(tools)) {
        fs.writeFileSync(path.join(bin, name), `#!/bin/sh\n${body}\n`);
        fs.chmodSync(path.join(bin, name), 0o755);
    }
    for (const [rel, body] of Object.entries(files)) {
        fs.mkdirSync(path.dirname(path.join(dir, rel)), { recursive: true });
        fs.writeFileSync(path.join(dir, rel), body);
    }
    return dir;
}

function uninstall(args, tools, files) {
    const dir = sandbox(tools, files);
    const env = { PATH: `${path.join(dir, "bin")}:/usr/bin:/bin`, HOME: path.join(dir, "home"), XDG_DATA_HOME: path.join(dir, "home/.local/share"), XDG_DATA_DIRS: path.join(dir, "usr/share") };
    const out = spawnSync("bash", [UNINSTALL, ...args], { env, encoding: "utf8" });
    fs.rmSync(dir, { recursive: true, force: true });
    return { status: out.status, stdout: out.stdout.trim().split(dir).join("$SANDBOX"), stderr: out.stderr.trim() };
}

const DESKTOP = "[Desktop Entry]\nType=Application\nName=Thing\nExec=thing\n";

test.describe("uninstall-app.sh", () => {
    test.it("asks dpkg who owns a system app and removes it through pkexec", () => {
        const tools = { "dpkg-query": 'echo "thing-gtk: $2"', "apt-get": 'echo "Remv thing-gtk [1.0]"', pkexec: "exit 0", pacman: "exit 1" };
        const files = { "usr/share/applications/thing.desktop": DESKTOP };
        assert.strictEqual(uninstall(["find", "thing"], tools, files).stdout, "apt\tthing-gtk\t$SANDBOX/usr/share/applications/thing.desktop");
        assert.strictEqual(uninstall(["plan", "thing"], tools, files).stdout, "pkexec env DEBIAN_FRONTEND=noninteractive apt-get remove -y thing-gtk");
    });

    test.it("refuses when apt would take other packages with it", () => {
        const tools = { "dpkg-query": 'echo "libthing: $2"', "apt-get": 'printf "Remv libthing [1]\\nRemv thing-gtk [1]\\n"', pkexec: "exit 0", pacman: "exit 1" };
        const out = uninstall(["remove", "thing"], tools, { "usr/share/applications/thing.desktop": DESKTOP });
        assert.strictEqual(out.status, 5);
        assert.strictEqual(out.stdout, "other packages need it: thing-gtk");
    });

    test.it("prefers the package over a copy of its desktop file in the home folder", () => {
        const tools = { pacman: '[ "$1" = -Qqo ] && case "$2" in */usr/share/*) echo thing ;; *) exit 1 ;; esac', pkexec: "exit 0" };
        const files = { "home/.local/share/applications/thing.desktop": DESKTOP, "usr/share/applications/thing.desktop": DESKTOP };
        assert.strictEqual(uninstall(["plan", "thing"], tools, files).stdout, "pkexec pacman -Rs --noconfirm -- thing");
    });

    test.it("hands flatpaks, Steam games and AppImages to their own tools", () => {
        const none = { pacman: "exit 1" };
        const flat = uninstall(["plan", "org.thing.App"], none, { "home/.local/share/flatpak/exports/share/applications/org.thing.App.desktop": `${DESKTOP}X-Flatpak=org.thing.App\n` });
        assert.strictEqual(flat.stdout, "flatpak uninstall -y --noninteractive --user -- org.thing.App");
        const steam = uninstall(["plan", "Some Game"], none, { "home/.local/share/applications/Some Game.desktop": "[Desktop Entry]\nName=Some Game\nExec=steam steam://rungameid/960090\n" });
        assert.strictEqual(steam.stdout, "xdg-open steam://uninstall/960090");
    });

    test.it("removes only the shortcut for a hand-made entry, and nothing outside home", () => {
        const none = { pacman: "exit 1" };
        assert.strictEqual(uninstall(["find", "mine"], none, { "home/.local/share/applications/mine.desktop": DESKTOP }).stdout, "entry\tmine.desktop\t$SANDBOX/home/.local/share/applications/mine.desktop");
        assert.strictEqual(uninstall(["find", "loose"], none, { "usr/share/applications/loose.desktop": DESKTOP }).status, 3);
        assert.strictEqual(uninstall(["find", "missing"], none, {}).status, 1);
    });

    test.it("finds a desktop file kept in a subfolder, whichever dash is the slash", () => {
        const tools = { pacman: '[ "$1" = -Qqo ] && echo thing', pkexec: "exit 0" };
        const files = { "usr/share/applications/kde-org/thing.desktop": DESKTOP };
        assert.strictEqual(uninstall(["find", "kde-org-thing"], tools, files).stdout, "pacman\tthing\t$SANDBOX/usr/share/applications/kde-org/thing.desktop");
    });

    test.it("says so when pkexec is missing, so the shell can fall back to a terminal", () => {
        const dir = sandbox({ pacman: '[ "$1" = -Qqo ] && echo thing' }, { "usr/share/applications/thing.desktop": DESKTOP });
        const core = path.join(dir, "core");
        fs.mkdirSync(core);
        for (const tool of ["sed", "head", "basename", "grep", "id", "cut", "sort", "tr"])
            fs.symlinkSync(spawnSync("sh", ["-c", `command -v ${tool}`], { encoding: "utf8" }).stdout.trim(), path.join(core, tool));
        const out = spawnSync("/bin/bash", [UNINSTALL, "remove", "thing"], { env: { PATH: `${path.join(dir, "bin")}:${core}`, BANDITSHELL_SYSTEM_PATH: `${path.join(dir, "bin")}:${core}`, HOME: path.join(dir, "home"), XDG_DATA_DIRS: path.join(dir, "usr/share") }, encoding: "utf8" });
        fs.rmSync(dir, { recursive: true, force: true });
        assert.strictEqual(out.status, 4);
    });
});

test.describe("tab completion", () => {
    test.it("offers the phrase while its first words are typed", () => {
        assert.deepStrictEqual(Search.suggestions("days u", {}), ["days until "]);
        assert.ok(Search.suggestions("da", {}).includes("days since "));
        assert.deepStrictEqual(Search.suggestions("x", {}), []);
    });

    test.it("offers what can follow the phrase, narrowed by what is typed", () => {
        assert.ok(Search.suggestions("days until ", {}).includes("days until christmas"));
        assert.deepStrictEqual(Search.suggestions("days until chr", {}), ["days until christmas", "days until christmas eve"]);
        assert.deepStrictEqual(Search.suggestions("days until christmas eve", {}), []);
    });

    test.it("fills places, workspaces and apps from what the shell knows", () => {
        assert.deepStrictEqual(Search.suggestions("time in to", { places: ["Tokyo", "Toronto", "Oslo"] }), ["time in tokyo", "time in toronto"]);
        assert.deepStrictEqual(Search.suggestions("focus workspace ", { workspaces: ["1", "6"] }), ["focus workspace 1", "focus workspace 6"]);
        assert.deepStrictEqual(Search.suggestions("time in", {}), []);
    });

    test.it("completes window directions and the other ways to name a workspace", () => {
        assert.deepStrictEqual(Search.suggestions("swap l", {}), ["swap left"]);
        assert.deepStrictEqual(Search.suggestions("focus ", {}), ["focus left", "focus right", "focus up", "focus down"]);
        assert.deepStrictEqual(Search.suggestions("move window to workspace ", { workspaces: ["2"] }), ["move window to workspace 2"]);
        assert.deepStrictEqual(Search.suggestions("go to workspace ", { workspaces: ["3"] }), ["go to workspace 3"]);
    });

    test.it("offers both playing apps and levels after volume, once each", () => {
        assert.deepStrictEqual(Search.suggestions("volume ", { playing: ["spotify"] }), ["volume spotify", "volume 25", "volume 50", "volume 75", "volume 100"]);
        assert.strictEqual(Search.suggestions("vol", { playing: ["spotify"] }).filter(t => t === "volume ").length, 1);
    });
});

test.describe("reminders", () => {
    const Ask = lib("modules/launcher/search.js", ["reminderAsk"]);

    test.it("leaves the label empty when only the time is given", () => {
        assert.strictEqual(Ask.reminderAsk("remind me in 20 min to").label, "");
        assert.strictEqual(Ask.reminderAsk("remind me at 15:00 to").label, "");
        assert.strictEqual(Ask.reminderAsk("remind me in 20 min to tomato soup").label, "tomato soup");
    });
});

test.describe("peek privacy", () => {
    test.it("never previews the text of files named like secrets", () => {
        for (const p of ["/d/client_secret_1201.json", "/h/.env", "/h/.env.local", "/h/.ssh/id_ed25519", "/d/api-key.txt", "/d/server.pem", "/d/passwords.kdbx", "/d/github-token.txt"])
            assert.ok(Search.isSecretish(p), p);
        for (const p of ["/h/.config/gh/hosts.yml", "/h/.ssh/config", "/d/my-key.json", "/d/auth.json", "/d/recovery-codes.txt", "/d/gcp-key.json", "/d/firebase-adminsdk-x.json"])
            assert.ok(Search.isSecretish(p), p);
        for (const p of ["/d/notes.md", "/h/Projects/banditshell/DESIGN.md", "/d/secretary/letter.txt", "/d/environment.md", "/d/author.md", "/d/hotplug.md", "/d/keyboard-layout.json", "/d/monkey.png", "/d/privateer.txt"])
            assert.ok(!Search.isSecretish(p), p);
    });
});

test.describe("rows you use come back first", () => {
    const groups = [{ key: "commands", title: "Commands", items: [
        { key: "command:lock", kind: "command", score: 2 },
        { key: "command:logout", kind: "command", score: 2 },
        { key: "command:lead", kind: "command", score: Infinity }
    ] }, { key: "apps", title: "Apps", items: [{ key: "app:x", kind: "app", score: 1 }] }];

    test.it("lifts a used row above an equal match and leaves the rest alone", () => {
        const out = Search.remembered(groups, key => key === "command:logout" ? 0.5 : 0);
        assert.deepStrictEqual(out[0].items.map(r => r.key), ["command:lead", "command:logout", "command:lock"]);
        assert.strictEqual(out[0].items[1].score, 2.5);
        assert.strictEqual(out[1], groups[1]);
    });

    test.it("never touches apps, which keep their own record, or rows already first", () => {
        const out = Search.remembered(groups, () => 0.9);
        assert.strictEqual(out[1].items[0].score, 1);
        assert.strictEqual(out[0].items[0].key, "command:lead");
    });
});

test.describe("no web search for tokens", () => {
    test.it("spots tokens, keys and long secrets but not ordinary text", () => {
        for (const t of ["jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.x", "ghp_a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6q7R8", "sk-proj-4f9a8b7c6d5e4f3a2b1c0d9e8f7a6b5c", "base64 decode aGVsbG8gd29ybGQgdGhpcyBpcyBhIHRlc3Q5OTk="])
            assert.ok(Search.looksLikeSecret(t), t);
        for (const t of ["how do magnets work", "firefox", "days until christmas", "https://example.com/a/b", "supercalifragilisticexpialidocious", "0123456789012345678901234567890123"])
            assert.ok(!Search.looksLikeSecret(t), t);
    });

    test.it("keeps only the terminal fallback for them", () => {
        const rows = Search.fallbackRows({ web: true, wikipedia: true, terminal: true }, "ghp_a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6q7R8", "");
        assert.deepStrictEqual(rows.map(r => r.id), ["terminal"]);
    });
});
