import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import os from "node:os";
import { spawnSync } from "node:child_process";

function loadLogic() {
    const src = fs.readFileSync(path.resolve("services/agent-limits.js"), "utf8").replace(/^\.pragma library\s*/m, "");
    const ctx = { Date, Math, Number, Array, JSON, isFinite };
    vm.createContext(ctx);
    vm.runInContext(src, ctx);
    return ctx;
}

const Logic = loadLogic();

test("enabledProviders respects fixed order and toggles", () => {
    assert.deepEqual(Array.from(Logic.enabledProviders({ claude: true, antigravity: true, codex: false })), ["claude", "antigravity"]);
    assert.deepEqual(Array.from(Logic.enabledProviders({ codex: true, claude: false, antigravity: false })), ["codex"]);
    assert.deepEqual(Array.from(Logic.enabledProviders({})), []);
});

test("remainingPercent and remainingFraction clamp bounds", () => {
    assert.equal(Logic.remainingPercent(85), 15);
    assert.equal(Logic.remainingPercent(0), 100);
    assert.equal(Logic.remainingPercent(120), 0);
    assert.equal(Logic.remainingPercent(-5), 100);
    assert.equal(Logic.remainingFraction(25), 0.75);
});

test("paceFraction computes remaining time ratio for left-filled bars", () => {
    const now = Date.parse("2026-11-26T04:00:00Z");
    assert.equal(Logic.paceFraction("2026-11-26T06:30:00Z", 300, now), 0.5);
    assert.equal(Logic.paceFraction("2026-11-26T03:00:00Z", 300, now), 0);
    assert.equal(Logic.paceFraction("2026-11-27T04:00:00Z", 300, now), 1);
    assert.ok(Math.abs(Logic.paceFraction("2026-11-27T04:00:00Z", 10080, now) - 1 / 7) < 0.001);
    assert.equal(Logic.paceFraction("", 300, now), -1);
});

test("formatReset uses T3 Code style durations", () => {
    const now = Date.parse("2026-11-26T04:00:00Z");
    assert.equal(Logic.formatReset("2026-11-27T06:00:00Z", now), "1d 2h");
    assert.equal(Logic.formatReset("2026-11-26T08:12:00Z", now), "4h 12m");
    assert.equal(Logic.formatReset("2026-11-26T04:25:00Z", now), "25m");
    assert.equal(Logic.formatReset("", now), "");
});

test("compactEntries excludes extra windows like Antigravity partnership group", () => {
    const providers = [
        {
            id: "antigravity",
            name: "Antigravity",
            primary: [{ id: "gemini-5h", usedPercent: 20 }],
            extra: [{ id: "3p-5h", usedPercent: 100 }]
        }
    ];
    const compact = Logic.compactEntries(providers);
    assert.equal(compact.length, 1);
    assert.equal(compact[0].id, "antigravity");
    assert.deepEqual(compact[0].windows, [{ id: "gemini-5h", usedPercent: 20 }]);
});

test("barHeight maps size presets for rail and expanded sidebar", () => {
    assert.equal(Logic.barHeight("small", true), 48);
    assert.equal(Logic.barHeight("normal", true), 76);
    assert.equal(Logic.barHeight("tall", true), 112);
    assert.equal(Logic.barHeight("huge", true), 156);
    assert.equal(Logic.barHeight("tall", false), 80);
    assert.equal(Logic.barHeight("unknown", true), 112);
});

test("mergeReadings keeps last good reading when a poll errors", () => {
    const prev = [{ id: "claude", name: "Claude", primary: [{ id: "seven_day", usedPercent: 85 }], extra: [], error: "" }];
    const incoming = [{ id: "claude", name: "Claude", primary: [], extra: [], error: "timeout" }];
    const merged = Logic.mergeReadings(prev, incoming, ["claude"]);
    assert.equal(merged.length, 1);
    assert.equal(merged[0].primary[0].usedPercent, 85);
    assert.equal(merged[0].error, "timeout");
});

test("paceNote turns the gap between usage left and time left into a break or wasted time", () => {
    assert.deepEqual({ ...Logic.paceNote(0.4, 0.6, 300) }, { kind: "ahead", time: "1h 0m" });
    assert.deepEqual({ ...Logic.paceNote(0.79, 0.85, 10080) }, { kind: "ahead", time: "10h 5m" });
    assert.deepEqual({ ...Logic.paceNote(0.9, 0.5, 10080) }, { kind: "behind", time: "2d 19h" });
    assert.deepEqual({ ...Logic.paceNote(0.5, 0.505, 300) }, { kind: "even", time: "" });
    assert.equal(Logic.paceNote(0.5, -1, 300), null);
    assert.equal(Logic.paceNote(0.5, 0.5, 0), null);
});

test("each provider keeps its own schedule from its last try", () => {
    const now = 1_000_000_000;
    const cfg = { minutes: 2 };
    const ids = list => Array.from(list);
    assert.deepEqual(ids(Logic.dueProviders(["claude", "antigravity"], { claude: now - 5000, antigravity: now - 5000 }, now, cfg)), []);
    assert.deepEqual(ids(Logic.dueProviders(["claude", "antigravity"], { claude: now - 120000, antigravity: now - 120000 }, now, cfg)), ["claude"]);
    assert.deepEqual(ids(Logic.dueProviders(["claude", "antigravity"], { claude: now - 5000, antigravity: now - 15 * 60000 }, now, cfg)), ["antigravity"]);
    assert.deepEqual(ids(Logic.dueProviders(["claude", "codex"], { claude: now - 5000 }, now, cfg)), ["codex"]);
    assert.deepEqual(ids(Logic.dueProviders(["claude"], { claude: now + 60000 }, now, cfg)), ["claude"]);
});

test("Antigravity waits at least its own interval", () => {
    assert.equal(Logic.providerTtl("claude", { minutes: 2 }), 120000);
    assert.equal(Logic.providerTtl("antigravity", { minutes: 2 }), 15 * 60000);
    assert.equal(Logic.providerTtl("antigravity", { minutes: 2, antigravityMinutes: 30 }), 30 * 60000);
    assert.equal(Logic.providerTtl("antigravity", { minutes: 60, antigravityMinutes: 30 }), 60 * 60000);
    assert.equal(Logic.providerTtl("codex", {}), 120000);
    assert.equal(Logic.providerTtl("claude", { minutes: 0 }), 60000);
    assert.equal(Logic.providerTtl("antigravity", { minutes: 2, antigravityMinutes: 0 }), 120000);
});

test("the update time is the oldest reading shown", () => {
    assert.equal(Logic.oldestReading([{ id: "claude", at: 900 }, { id: "antigravity", at: 300 }, { id: "codex" }]), 300);
    assert.equal(Logic.oldestReading([{ id: "claude", error: "no token" }]), 0);
});

test("markTried stamps only the providers asked for", () => {
    const next = Logic.markTried({ claude: 1, antigravity: 2 }, ["claude"], 9);
    assert.deepEqual({ ...next }, { claude: 9, antigravity: 2 });
});

test("readStore survives bad files", () => {
    const bad = Logic.readStore("{oops");
    assert.deepEqual({ ...bad.tried }, {});
    assert.equal(bad.providers.length, 0);
    const kept = Logic.readStore(JSON.stringify({ tried: { claude: 5, codex: "x" }, fetchedAt: 4, providers: [{ id: "claude" }] }));
    assert.deepEqual({ ...kept.tried }, { claude: 5 });
    assert.equal(kept.providers.length, 1);
    assert.equal(Logic.readStore(JSON.stringify({ providers: [null, 3, { id: "codex" }] })).providers.length, 1);
});

test("readStore carries an older file's schedule over", () => {
    const kept = Logic.readStore(JSON.stringify({ triedAt: 5, asked: ["claude", "antigravity", 7], providers: [] }));
    assert.deepEqual({ ...kept.tried }, { claude: 5, antigravity: 5 });
});

test("keepReadings keeps a disabled provider's last reading", () => {
    const old = [{ id: "claude", primary: [{ usedPercent: 10 }] }, { id: "codex", primary: [{ usedPercent: 50 }] }];
    const next = Logic.keepReadings(old, [{ id: "claude", primary: [{ usedPercent: 20 }] }, null], 777);
    assert.equal(next.length, 2);
    assert.equal(next.find(p => p.id === "claude").primary[0].usedPercent, 20);
    assert.equal(next.find(p => p.id === "claude").at, 777);
    assert.equal(next.find(p => p.id === "codex").primary[0].usedPercent, 50);
});

test("pickReadings keeps an error reading so it waits for the schedule", () => {
    const kept = [{ id: "claude", primary: [], error: "HTTP Error 429" }, { id: "antigravity", primary: [{ usedPercent: 5 }] }];
    const picked = Logic.pickReadings(kept, ["antigravity", "claude"]);
    assert.equal(picked.map(p => p.id).join(","), "antigravity,claude");
    assert.equal(Logic.pickReadings(kept, ["codex"]).length, 0);
});

test("a widget shows the installed providers until one is switched", () => {
    assert.deepEqual(Array.from(Logic.chosenProviders({}, ["claude", "codex"], ["antigravity"])), ["claude", "codex"]);
    assert.deepEqual(Array.from(Logic.chosenProviders({ "provider.codex": false, "provider.antigravity": true }, ["claude", "codex"], [])), ["claude", "antigravity"]);
    assert.deepEqual(Array.from(Logic.chosenProviders({}, null, ["antigravity"])), ["antigravity"]);
    assert.deepEqual(Array.from(Logic.chosenProviders({ "provider.claude": "yes" }, [], [])), []);
});

test("windows are keyed by kind and model, whatever their duration or label", () => {
    assert.equal(Logic.windowKey({ kind: "session", label: "5-hour" }), "session");
    assert.equal(Logic.windowKey({ label: "Weekly", durationMins: 10080 }), "weekly");
    assert.equal(Logic.windowKey({ label: "5-hour", durationMins: 300 }), "session");
    assert.equal(Logic.windowKey({ kind: "weekly", label: "Weekly · Fable" }), "weekly:fable");
    assert.equal(Logic.windowKey({ kind: "session", label: "5-hour · Claude and GPT models" }), "session:claude and gpt models");
    assert.equal(Logic.windowKey({ kind: "other", label: "Burst" }), "other:burst");
});

test("window choices list 5-hour, Daily and Weekly first, then every model the data has", () => {
    const readings = [
        { id: "claude", primary: [{ kind: "weekly", label: "Weekly" }], extra: [{ kind: "weekly", label: "Weekly · Fable" }] },
        { id: "antigravity", primary: [{ kind: "session", label: "5-hour" }], extra: [{ kind: "weekly", label: "Weekly · Claude and GPT models" }, { kind: "weekly", label: "Weekly · Fable" }] }
    ];
    assert.deepEqual(Array.from(Logic.windowChoices(readings).map(c => c.key)), ["session", "daily", "weekly", "weekly:fable", "weekly:claude and gpt models"]);
    assert.deepEqual(Array.from(Logic.windowChoices([]).map(c => c.label)), ["5-hour", "Daily", "Weekly"]);
});

test("model windows show only on the large size until switched on", () => {
    assert.equal(Logic.windowOn({}, "medium", "weekly"), true);
    assert.equal(Logic.windowOn({}, "medium", "weekly:fable"), false);
    assert.equal(Logic.windowOn({}, "large", "weekly:fable"), true);
    assert.equal(Logic.windowOn({ "windows.medium.weekly:fable": true }, "medium", "weekly:fable"), true);
    assert.equal(Logic.windowOn({ "windows.small.session": false }, "small", "session"), false);
});

test("hidden windows leave the list, and a provider with none left goes too", () => {
    const readings = [
        { id: "claude", name: "Claude", primary: [{ kind: "session", label: "5-hour" }, { kind: "weekly", label: "Weekly" }], extra: [{ kind: "weekly", label: "Weekly · Fable" }], error: "" },
        { id: "antigravity", name: "Antigravity", primary: [{ kind: "session", label: "5-hour" }], extra: [], error: "" },
        { id: "codex", primary: [], extra: [], error: "not signed in" }
    ];
    const ids = ["claude", "antigravity", "codex"];
    const medium = Logic.shownProviders(readings, ids, { "windows.medium.session": false }, "medium");
    assert.deepEqual(Array.from(medium.map(p => p.id)), ["claude", "codex"]);
    assert.deepEqual(Array.from(medium[0].windows.map(w => w.label)), ["Weekly"]);
    assert.equal(medium[1].name, "Codex");
    assert.equal(medium[1].error, "not signed in");
    const large = Logic.shownProviders(readings, ["claude"], {}, "large");
    assert.deepEqual(Array.from(large[0].windows.map(w => w.label)), ["5-hour", "Weekly", "Weekly · Fable"]);
});

test("Claude and Gemini (Antigravity) get an artificial daily bar sliced into 1/7 per day resetting at 5 AM local time", () => {
    const local = (y, m, d, h, min = 0) => new Date(y, m - 1, d, h, min, 0, 0);
    const weeklyReset = local(2026, 12, 18, 5, 0).toISOString();
    const readings = [
        {
            id: "claude",
            name: "Claude",
            primary: [{ id: "seven_day", kind: "weekly", label: "Weekly", usedPercent: 14, resetsAt: weeklyReset, durationMins: 10080 }],
            extra: [],
            error: ""
        },
        {
            id: "antigravity",
            name: "Antigravity",
            primary: [{ id: "gemini-weekly", kind: "weekly", label: "Weekly", usedPercent: 40, resetsAt: weeklyReset, durationMins: 10080 }],
            extra: [],
            error: ""
        },
        {
            id: "codex",
            name: "Codex",
            primary: [{ id: "codex-weekly", kind: "weekly", label: "Weekly", usedPercent: 20, resetsAt: weeklyReset, durationMins: 10080 }],
            extra: [],
            error: ""
        }
    ];

    const day1 = local(2026, 12, 11, 12, 30).getTime();
    const shown1 = Logic.shownProviders(readings, ["claude", "antigravity", "codex"], {}, "medium", day1);
    assert.deepEqual(Array.from(shown1[0].windows.map(w => w.label)), ["Daily", "Weekly"]);
    assert.equal(shown1[0].windows[0].id, "claude-daily");
    assert.equal(shown1[0].windows[0].usedPercent, 98);
    assert.equal(shown1[0].windows[0].overuse, 0);
    assert.equal(shown1[0].windows[0].surplus, 0);
    assert.equal(shown1[0].windows[0].resetsAt, local(2026, 12, 12, 5, 0).toISOString());
    assert.equal(shown1[0].windows[0].durationMins, 1440);
    assert.deepEqual(Array.from(shown1[1].windows.map(w => w.label)), ["Daily", "Weekly"]);
    assert.equal(shown1[1].windows[0].id, "antigravity-daily");
    assert.equal(shown1[1].windows[0].usedPercent, 100);
    assert.equal(shown1[1].windows[0].overuse, 1.8);
    assert.equal(shown1[1].windows[0].surplus, 0);
    assert.deepEqual(Array.from(shown1[2].windows.map(w => w.label)), ["Weekly"]);

    const overReadings = [{ ...readings[0], primary: [{ ...readings[0].primary[0], usedPercent: 20 }] }];
    const shownOver = Logic.shownProviders(overReadings, ["claude"], {}, "medium", day1);
    assert.equal(shownOver[0].windows[0].usedPercent, 100);
    assert.equal(shownOver[0].windows[0].overuse, 0.4);
    assert.equal(shownOver[0].windows[0].surplus, 0);

    const day2 = local(2026, 12, 12, 5, 0).getTime();
    const shownDay2 = Logic.shownProviders(overReadings, ["claude"], {}, "medium", day2);
    assert.equal(shownDay2[0].windows[0].usedPercent, 40);
    assert.equal(shownDay2[0].windows[0].overuse, 0);
    assert.equal(shownDay2[0].windows[0].surplus, 0);
    assert.equal(shownDay2[0].windows[0].resetsAt, local(2026, 12, 13, 5, 0).toISOString());

    const shownDay2Fresh = Logic.shownProviders(readings, ["claude"], {}, "medium", day2);
    assert.equal(shownDay2Fresh[0].windows[0].usedPercent, 0);
    assert.equal(shownDay2Fresh[0].windows[0].overuse, 0);
    assert.equal(shownDay2Fresh[0].windows[0].surplus, 0.02);

    const day4 = local(2026, 12, 14, 12, 0).getTime();
    const surplusReadings = [
        { ...readings[0], primary: [{ ...readings[0].primary[0], usedPercent: 20 }] },
        { ...readings[1], primary: [{ ...readings[1].primary[0], usedPercent: 30 }] }
    ];
    const shownSurplus = Logic.shownProviders(surplusReadings, ["claude", "antigravity"], {}, "medium", day4);
    assert.equal(shownSurplus[0].windows[0].usedPercent, 0);
    assert.equal(shownSurplus[0].windows[0].overuse, 0);
    assert.equal(shownSurplus[0].windows[0].surplus, 1.6);
    assert.equal(shownSurplus[1].windows[0].usedPercent, 0);
    assert.equal(shownSurplus[1].windows[0].overuse, 0);
    assert.equal(shownSurplus[1].windows[0].surplus, 0.9);

    const barelyUsed = [{ ...readings[0], primary: [{ ...readings[0].primary[0], usedPercent: 1 }] }];
    const shownBarelyUsed = Logic.shownProviders(barelyUsed, ["claude"], {}, "medium", day4);
    assert.equal(shownBarelyUsed[0].windows[0].surplus, 2.93);

    const hidden = Logic.shownProviders(readings, ["claude"], { "windows.medium.daily": false }, "medium", day1);
    assert.deepEqual(Array.from(hidden[0].windows.map(w => w.label)), ["Weekly"]);
});

test("the daily bar counts every saved day in full, however many days are left", () => {
    const nowMs = new Date(2026, 11, 14, 12, 0).getTime();
    const surplusWith = daysAfterToday => {
        const resetsAt = new Date(2026, 11, 15 + daysAfterToday, 5, 0).toISOString();
        return Logic.dailyWindowFromWeekly({ usedPercent: 0, resetsAt, durationMins: 10080 }, nowMs, "claude").surplus;
    };
    assert.deepEqual([6, 5, 3, 0].map(surplusWith), [0, 1, 3, 6]);
});

test("every saved day turns a richer, brighter gold until it is pure, and never red", () => {
    const luminance = ({ hue, saturation, lightness }) => {
        const channel = n => {
            const k = (n + hue * 12) % 12;
            const v = lightness - saturation * Math.min(lightness, 1 - lightness) * Math.max(-1, Math.min(k - 3, 9 - k, 1));
            return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
        };
        return 0.2126 * channel(0) + 0.7152 * channel(8) + 0.0722 * channel(4);
    };
    for (const light of [false, true]) {
        const tones = [1, 2, 3, 4, 5, 6].map(level => Logic.goldTone(level, light));
        for (const tone of tones)
            for (const part of [tone.shine, tone.body, tone.dusk, tone.shade])
                assert.ok(part.hue > 30 / 360 && part.hue < 60 / 360);
        for (let i = 1; i < tones.length; i++) {
            assert.ok(tones[i].body.saturation > tones[i - 1].body.saturation);
            assert.ok(tones[i].gleam > tones[i - 1].gleam);
            assert.ok(luminance(tones[i].body) > luminance(tones[i - 1].body), `level ${i + 1} is brighter`);
        }
        assert.deepEqual(Logic.goldTone(9, light), tones[5]);
        assert.deepEqual(Logic.goldTone(NaN, light), tones[0]);
    }
});

test("unionIds keeps the provider order and drops repeats", () => {
    assert.deepEqual(Array.from(Logic.unionIds(["codex", "claude"], ["claude", "antigravity", "other"])), ["claude", "antigravity", "codex"]);
});

test("the installed list survives the store and the probe's output", () => {
    assert.deepEqual(Array.from(Logic.readStore(JSON.stringify({ providers: [], installed: ["codex", "x", "codex", "claude"] })).installed), ["codex", "claude"]);
    assert.equal(Logic.readStore(JSON.stringify({ providers: [] })).installed, null);
    assert.deepEqual(Array.from(Logic.parseInstalled('{"installed": ["antigravity"]}\n')), ["antigravity"]);
    assert.equal(Logic.parseInstalled("oops"), null);
});

test("the probe finds a provider by the file its reader needs", () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "agent-limits-"));
    try {
        fs.mkdirSync(path.join(home, ".codex"));
        fs.writeFileSync(path.join(home, ".codex", "auth.json"), "{}");
        const run = spawnSync("python3", ["-I", path.resolve("scripts/agent-limits.py"), "--installed"], { encoding: "utf8", env: { HOME: home, AGY_BIN: path.join(home, "agy"), PATH: process.env.PATH } });
        assert.equal(run.status, 0, run.stderr);
        assert.deepEqual(JSON.parse(run.stdout), { installed: ["codex"] });
    } finally {
        fs.rmSync(home, { recursive: true, force: true });
    }
});
