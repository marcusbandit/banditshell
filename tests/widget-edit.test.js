const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");

function load() {
    const src = fs.readFileSync(path.join(ROOT, "services/widget-edit.js"), "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { WIDGETS, widgetMeta, modelLabel, modelSummary, targets, optionFlag, shorten, threadTitle, screenshotPathFor, statePayload, stateSummary, stateTooltip, optionsPayload, optionsSummary, optionsTooltip, buildPrompt, buildCommand, buildSendCommand, parseQuestions, formatAnswers, resolveThreadState, applyLaunchResult, leavesTracking, parseLaunchResult, startRequest, awaitRepair, mender, withDraft, returnDraft, dropSentDraft, forgetDrafts, parseDrafts, newestModel, currentModels };`)();
}

const Edit = load();

test("every built-in desktop widget maps to existing files", () => {
    const expected = ["clock", "weather", "media", "system", "limits", "builds", "actions", "reminders"];
    assert.deepStrictEqual(Object.keys(Edit.WIDGETS), expected);
    for (const key of expected) {
        const meta = Edit.widgetMeta(key);
        assert.ok(meta.label.length > 0, key);
        assert.ok(meta.files.length > 0, key);
        for (const file of meta.files)
            assert.ok(fs.existsSync(path.join(ROOT, file)), `${key} references missing file ${file}`);
    }
});

test("widgetMeta honours explicit overrides and falls back cleanly for unknown widgets", () => {
    const custom = Edit.widgetMeta("weather", "Local Weather", ["modules/desktop/WeatherWidget.qml"]);
    assert.deepStrictEqual(custom, {
        key: "weather",
        label: "Local Weather",
        files: ["modules/desktop/WeatherWidget.qml"]
    });
    assert.deepStrictEqual(Edit.widgetMeta("pomodoro"), {
        key: "pomodoro",
        label: "Pomodoro",
        files: []
    });
});

test("targets build Claude and Gemini entries with readable summaries and omit blank models", () => {
    const both = Edit.targets({
        claudeProvider: "claudeAgent",
        claudeModel: "claude-opus-5-5",
        claudeEffort: "medium",
        geminiProvider: "antigravity",
        geminiModel: "gemini-4-neon",
        geminiEffort: "medium"
    });
    assert.strictEqual(both.length, 2);
    assert.deepStrictEqual(both[0], {
        id: "claude",
        name: "Claude",
        action: "Edit with Claude",
        provider: "claudeAgent",
        model: "claude-opus-5-5",
        effort: "medium",
        detail: "Opus 5.5 · medium"
    });
    assert.deepStrictEqual(both[1], {
        id: "gemini",
        name: "Gemini",
        action: "Edit with Gemini",
        provider: "antigravity",
        model: "gemini-4-neon",
        effort: "medium",
        detail: "Gemini 4 Neon · medium"
    });

    const one = Edit.targets({
        claudeModel: "",
        geminiModel: "gemini-4-neon",
        geminiEffort: "high"
    });
    assert.strictEqual(one.length, 1);
    assert.strictEqual(one[0].id, "gemini");
    assert.strictEqual(one[0].detail, "Gemini 4 Neon · high");
});

test("Claude targets always pick the newest model of the configured family", () => {
    const available = { claudeAgent: ["claude-fable-5-2", "claude-opus-5-6", "claude-opus-5-10", "claude-sonnet-5-6", "claude-opus-4-6-20251117"] };
    assert.strictEqual(Edit.targets({ claudeModel: "opus" }, available)[0].model, "claude-opus-5-10");
    assert.strictEqual(Edit.targets({ claudeModel: "claude-opus-5-5" }, available)[0].detail, "Opus 5.10");
    assert.strictEqual(Edit.newestModel("sonnet", available.claudeAgent), "claude-sonnet-5-6");
    assert.strictEqual(Edit.newestModel("opus", []), "opus");
    assert.strictEqual(Edit.newestModel("gemini-4-neon", available.claudeAgent), "gemini-4-neon");
    assert.deepStrictEqual(Edit.currentModels(JSON.stringify({ manifest: { currentModels: available } })), available);
    assert.deepStrictEqual(Edit.currentModels("not json"), {});
});

test("optionFlag maps effort to each provider's option id and passes explicit pairs through", () => {
    assert.strictEqual(Edit.optionFlag("claudeAgent", "medium"), "effort=medium");
    assert.strictEqual(Edit.optionFlag("antigravity", "medium"), "thought_level=medium");
    assert.strictEqual(Edit.optionFlag("codex", "high"), "reasoningEffort=high");
    assert.strictEqual(Edit.optionFlag("opencode", "low"), "variant=low");
    assert.strictEqual(Edit.optionFlag("antigravity", "thought_level=high"), "thought_level=high");
    assert.strictEqual(Edit.optionFlag("claudeAgent", ""), "");
});

test("buildPrompt attaches screenshot path and JSON state and respects detaching", () => {
    const ctx = {
        key: "weather",
        label: "Weather",
        files: Edit.WIDGETS.weather.files,
        form: "strip",
        rest: "strip",
        opens: "large",
        expanded: false,
        forms: ["small", "strip", "medium", "large"],
        situation: "",
        sizes: { default: "strip" },
        clearAtRest: true,
        chosen: { align: "right", place: true },
        output: "HDMI-A-1",
        cells: { cols: 16, rows: 12 },
        restCells: { cols: 16, rows: 12 },
        pixels: { x: 100, y: 80, width: 420, height: 280 },
        grid: { px: 26, py: 24, gap: 16, areaWidth: 2560, areaHeight: 1440 },
        placement: { side: "right", edge: "top" },
        data: { place: "Copenhagen", current: { tempC: 4 } }
    };
    const prompt = Edit.buildPrompt(ctx, "Make the temperature larger in strip size", {
        screenshotPath: "/tmp/weather-123.png",
        includeState: true
    });

    assert.ok(prompt.includes('desktop widget "Weather" (key: "weather")'));
    assert.ok(prompt.includes("Make the temperature larger in strip size"));
    assert.ok(prompt.includes("/tmp/weather-123.png"));
    assert.ok(prompt.includes("Attached current widget state:"));
    assert.ok(prompt.includes('"form": "strip"'));
    assert.ok(prompt.includes('"cols": 16'));
    assert.ok(prompt.includes('"rows": 12'));
    assert.ok(prompt.includes('"place": "Copenhagen"'));
    assert.ok(prompt.includes('"align": "right"'));
    assert.ok(prompt.includes("- modules/desktop/WeatherWidget.qml"));
    assert.ok(prompt.includes('Only modify the "Weather" widget'));
    assert.ok(prompt.includes("Do not change any other desktop widget"));

    const minimal = Edit.buildPrompt(ctx, "Tweak it", { screenshotPath: "", includeState: false });
    assert.ok(!minimal.includes("Attached screenshot"));
    assert.ok(!minimal.includes("Attached current widget state"));
    assert.strictEqual(Edit.stateSummary(ctx), "strip · 16 × 12");
    assert.ok(Edit.stateTooltip(ctx).includes("16 × 12 · 420 × 280 px"));
    assert.ok(Edit.stateTooltip(ctx).includes("Options: 2 saved"));
    assert.ok(Edit.stateTooltip(ctx).includes("Live widget data attached"));
    assert.ok(!Edit.stateTooltip(ctx).includes("align=right"));
    assert.strictEqual(Edit.screenshotPathFor("/cache/widget-edit/", "weather", 42), "/cache/widget-edit/weather-42.png");
});

test("buildCommand constructs t3 thread start args for Claude and Gemini", () => {
    const targets = Edit.targets({
        claudeProvider: "claudeAgent",
        claudeModel: "claude-opus-5-5",
        claudeEffort: "medium",
        geminiProvider: "antigravity",
        geminiModel: "gemini-4-neon",
        geminiEffort: "medium"
    });
    assert.deepStrictEqual(
        Edit.buildCommand("/repo", targets[0], "Edit Weather widget: Bigger font"),
        [
            "t3", "thread", "start", "--json",
            "--title", "Edit Weather widget: Bigger font",
            "--provider", "claudeAgent",
            "--model", "claude-opus-5-5",
            "--option", "effort=medium",
            "/repo", "-"
        ]
    );
    assert.deepStrictEqual(
        Edit.buildCommand("/repo", targets[1], "Edit Clock widget: Dim seconds"),
        [
            "t3", "thread", "start", "--json",
            "--title", "Edit Clock widget: Dim seconds",
            "--provider", "antigravity",
            "--model", "gemini-4-neon",
            "--option", "thought_level=medium",
            "/repo", "-"
        ]
    );
});

test("parseLaunchResult handles JSON output, plain output and failures", () => {
    assert.deepStrictEqual(
        Edit.parseLaunchResult('{"threadId":"abc","link":"https://app.t3.codes/threads/x/abc"}\n', "", 0),
        { ok: true, threadId: "abc", link: "https://app.t3.codes/threads/x/abc", editId: "", error: "" }
    );
    assert.deepStrictEqual(
        Edit.parseLaunchResult("", "server not running\n", 1),
        { ok: false, threadId: "", link: "", error: "server not running" }
    );
    const traced = "[21:09:51.923] ERROR (#1): MigrationError: This build is too old. Update it.\n    at file:///x/a.mjs:1:2\n    at run (definition) (file:///x/b.mjs:3:4)\n";
    assert.strictEqual(Edit.parseLaunchResult("", traced, 1).error, "This build is too old. Update it.");
});

test("a launch without a usable thread id fails instead of tracking nothing", () => {
    assert.strictEqual(Edit.parseLaunchResult("", "", 0).ok, false);
    assert.strictEqual(Edit.parseLaunchResult("Thread started somewhere\n", "", 0).ok, false);
    assert.strictEqual(Edit.parseLaunchResult('{"link":"https://app.t3.codes/threads/x"}', "", 0).ok, false);
    assert.strictEqual(Edit.parseLaunchResult('{"id":"abc"}', "", 0).threadId, "abc");
});

test("a launch only updates the job it started, and a failed launch marks it failed", () => {
    const jobB = { widgetKey: "weather", token: "b", status: "working", threadId: "" };
    const fromA = Edit.applyLaunchResult(jobB, "a", { ok: true, threadId: "thread-a", link: "" }, 5);
    assert.strictEqual(fromA, jobB);
    const fromB = Edit.applyLaunchResult(jobB, "b", { ok: true, threadId: "thread-b", link: "https://app.t3.codes/threads/x/thread-b" }, 5);
    assert.strictEqual(fromB.threadId, "thread-b");
    assert.strictEqual(fromB.status, "working");
    const failed = Edit.applyLaunchResult(jobB, "b", { ok: false, threadId: "", link: "", error: "server not running" }, 5);
    assert.strictEqual(failed.status, "failed");
    assert.strictEqual(failed.error, "server not running");
    assert.strictEqual(failed.finishedAt, 5);
    assert.strictEqual(Edit.applyLaunchResult(null, "b", { ok: true, threadId: "t" }, 5), null);
});

test("a create job leaves tracking once it asks or fails, an edit job stays", () => {
    assert.strictEqual(Edit.leavesTracking({ create: true, status: "question" }), true);
    assert.strictEqual(Edit.leavesTracking({ create: true, status: "failed" }), true);
    assert.strictEqual(Edit.leavesTracking({ create: true, status: "working" }), false);
    assert.strictEqual(Edit.leavesTracking({ create: true, status: "done" }), false);
    assert.strictEqual(Edit.leavesTracking({ status: "question" }), false);
    assert.strictEqual(Edit.leavesTracking({ status: "failed" }), false);
});

test("the start request leaves the folder, the check and the project for the engine to fill in", () => {
    const job = {
        context: { key: "clock", label: "Clock" }, promptContext: { key: "clock", label: "Clock" }, mode: "widget", feedback: "Bigger",
        title: "Edit Clock widget: Bigger", attachments: {}, target: { provider: "claudeAgent", model: "m", effort: "high" }
    };
    const ask = Edit.startRequest(job, "/live/shell", {});
    assert.deepStrictEqual(ask.command.slice(-2), ["@PROJECT@", "-"]);
    assert.ok(ask.prompt.includes("Work only in `@EDIT_DIR@`") && ask.prompt.includes("run `@EDIT_CHECK@`"));
    assert.ok(ask.livePrompt.includes("Edit the files directly in `/live/shell`"));
});

test("a failed edit that repairs itself stays quiet, a cancelled one does not", () => {
    const job = { editId: "clock-1", status: "failed", error: "The edit run failed", startedAt: 1000, finishedAt: 5000 };
    assert.strictEqual(Edit.awaitRepair(job, 6000).status, "working");
    assert.strictEqual(Edit.awaitRepair(job, 1000 + 3600000), null);
    const cancelled = Object.assign({}, job, { error: "The edit run was cancelled" });
    assert.strictEqual(Edit.awaitRepair(cancelled, 6000), cancelled);
    const direct = Object.assign({}, job, { editId: "" });
    assert.strictEqual(Edit.awaitRepair(direct, 6000), direct);
});

test("parseQuestions extracts numbered questions with bullet options and direct fallback questions", () => {
    const reply = [
        "Before I change this widget, two quick things:",
        "",
        "Questions:",
        "1. Should this apply to every size or only medium?",
        "- Every size",
        "- Only medium",
        "2. Do you want the label hidden as well?",
        "- Yes",
        "- No"
    ].join("\n");
    const parsed = Edit.parseQuestions(reply);
    assert.strictEqual(parsed.length, 2);
    assert.strictEqual(parsed[0].question, "Should this apply to every size or only medium?");
    assert.deepStrictEqual(parsed[0].options.map(o => o.label), ["Every size", "Only medium"]);
    assert.strictEqual(parsed[1].question, "Do you want the label hidden as well?");
    assert.strictEqual(Edit.parseQuestions("All done, updated the font size cleanly.").length, 0);
    assert.strictEqual(Edit.parseQuestions("Should I keep the humidity row?").length, 1);
});

test("formatAnswers and buildSendCommand build structured replies", () => {
    const qs = [
        { question: "Which size?" },
        { question: "Hide label?" }
    ];
    const body = Edit.formatAnswers(qs, ["Only medium", "Yes"]);
    assert.ok(body.includes("1. Which size?"));
    assert.ok(body.includes("Answer: Only medium"));
    assert.ok(body.includes("2. Hide label?"));
    assert.ok(body.includes("Answer: Yes"));
    assert.ok(body.lastIndexOf("Full send.") > body.lastIndexOf("Answer: Yes"));
    assert.ok(Edit.formatAnswers([], ["Yes"]).includes("Full send."));
    assert.strictEqual(Edit.formatAnswers([], [""]).trim(), "");
    assert.deepStrictEqual(Edit.buildSendCommand("tid-1"), ["t3", "thread", "send", "--json", "tid-1", "-"]);
});

test("resolveThreadState transitions between working, question, done and failed", () => {
    const base = {
        widgetKey: "weather",
        threadId: "t1",
        status: "working",
        questions: [],
        runId: "run:1",
        awaitingRunAfter: ""
    };
    const running = Edit.resolveThreadState(base, { found: true, runId: "run:1", runStatus: "running", threadStatus: "running" });
    assert.strictEqual(running.status, "working");

    const asked = Edit.resolveThreadState(base, {
        found: true,
        runId: "run:1",
        runStatus: "completed",
        threadStatus: "completed",
        lastMessage: "Questions:\n1. Left or right?\n- Left\n- Right"
    });
    assert.strictEqual(asked.status, "question");
    assert.strictEqual(asked.questions.length, 1);

    const waiting = Edit.resolveThreadState(Object.assign({}, base, { awaitingRunAfter: "run:1" }), {
        found: true,
        runId: "run:1",
        runStatus: "completed",
        threadStatus: "completed",
        lastMessage: "Questions:\n1. Left or right?"
    });
    assert.strictEqual(waiting.status, "working");

    const done = Edit.resolveThreadState(base, {
        found: true,
        runId: "run:2",
        runStatus: "completed",
        threadStatus: "completed",
        lastMessage: "Updated the Weather widget font size."
    });
    assert.strictEqual(done.status, "done");

    const blocked = Edit.resolveThreadState(base, {
        found: true,
        runId: "run:2",
        runStatus: "running",
        threadStatus: "running",
        blockingRequest: true,
        toolQuestions: [{ question: "Keep border?", options: [{ label: "Yes", description: "" }] }]
    });
    assert.strictEqual(blocked.status, "question");
    assert.strictEqual(blocked.blockingRequest, true);
    assert.strictEqual(blocked.questions.length, 1);
});

test("options mode builds settings-scoped prompt, summary, tooltip and title", () => {
    const ctx = {
        key: "weather",
        label: "Weather",
        files: Edit.WIDGETS.weather.files,
        clearAtRest: false,
        chosen: { align: "left", place: true },
        optionDefs: [
            { kind: "choice", key: "align", label: "Align" },
            { kind: "separator" },
            { kind: "toggle", key: "place", label: "Place" }
        ],
        situations: []
    };
    assert.strictEqual(Edit.optionsSummary(ctx), "2 options");
    assert.ok(Edit.optionsTooltip(ctx).includes("Align, Place"));
    assert.strictEqual(Edit.threadTitle(ctx, "Add a feels-like toggle", "options"), "Edit Weather widget settings: Add a feels-like toggle");
    const prompt = Edit.buildPrompt(ctx, "Add a feels-like toggle", {
        mode: "options",
        screenshotPath: "/tmp/weather-settings-1.png",
        includeState: true
    });
    assert.ok(prompt.includes("Edit the widget settings (Widget options)"));
    assert.ok(prompt.includes("Attached screenshot of the current widget settings panel"));
    assert.ok(prompt.includes("/tmp/weather-settings-1.png"));
    assert.ok(prompt.includes('"declaredOptions"'));
    assert.ok(prompt.includes("WidgetOptions.qml"));
});

test("create mode and blank widget prompts carry placement and cell size without unnecessary attachments", () => {
    const createPrompt = Edit.buildPrompt({
        output: "HDMI-A-1",
        at: { x: 400, y: 200 },
        grid: { px: 26, py: 24, gap: 16 }
    }, "Build a Pomodoro countdown widget", { mode: "create", screenshotPath: "", includeState: true });
    assert.ok(createPrompt.includes("Create a new desktop widget in Banditshell"));
    assert.ok(createPrompt.includes("Build a Pomodoro countdown widget"));
    assert.ok(!createPrompt.includes("Attached screenshot"));
    assert.ok(createPrompt.includes("HDMI-A-1"));
    assert.strictEqual(Edit.threadTitle({}, "Build a Pomodoro countdown widget", "create"), "Create desktop widget: Build a Pomodoro countdown widget");

    const blankPrompt = Edit.buildPrompt({
        key: "blank-1",
        label: "Blank widget",
        isBlank: true,
        cells: { cols: 15, rows: 3 },
        data: { blank: true, cols: 15, rows: 3 }
    }, "Turn this into a Spotify queue bar", { mode: "widget", screenshotPath: "/tmp/blank-1.png", includeState: true });
    assert.ok(blankPrompt.includes('replace the blank placeholder widget "blank-1" (15 × 3 cells)'));
    assert.ok(blankPrompt.includes('"cols": 15'));
    assert.ok(blankPrompt.includes('"rows": 3'));
    assert.ok(blankPrompt.includes("/tmp/blank-1.png"));
});

test("every prompt applies the edit live, asks nothing and settles its thread", () => {
    const ctx = { key: "weather", label: "Weather" };
    for (const mode of ["widget", "options", "create"]) {
        const direct = Edit.buildPrompt(ctx, "Bigger", { mode, liveDir: "/live/shell" });
        assert.ok(direct.includes("Edit the files directly in `/live/shell`"), mode);
        const prompt = Edit.buildPrompt(ctx, "Bigger", { mode, liveDir: "/live/shell", editDir: "/edits/1/tree", checkCommand: "check 1" });
        assert.ok(prompt.includes("Work only in `/edits/1/tree`") && prompt.includes("run `check 1`"), mode);
        assert.ok(!prompt.includes("/live/shell"), mode);
        assert.ok(prompt.includes("Never ask a question"), mode);
        assert.ok(prompt.includes('t3_thread_organize` with `{"action": "settle"}`'), mode);
        assert.ok(!prompt.includes("If you must ask questions"), mode);
        for (const text of [direct, prompt])
            assert.ok(text.lastIndexOf("Full send. Use the `full-send` skill") > text.lastIndexOf("t3_thread_organize"), mode);
    }
});

test("a finished run reports whether its thread settled, and a new widget never waits on a question", () => {
    const polled = { found: true, runId: "run:1", runStatus: "completed", lastMessage: "Want it bigger?" };
    const job = { threadId: "t1", status: "working", create: true };
    assert.strictEqual(Edit.resolveThreadState(job, polled).status, "done");
    assert.strictEqual(Edit.resolveThreadState(job, polled).settled, false);
    assert.strictEqual(Edit.resolveThreadState(job, Object.assign({ settled: true }, polled)).settled, true);
});

test("a fresh thread with no run yet stays working", () => {
    const job = { threadId: "t1", status: "working", startedAt: 10000 };
    const empty = Edit.resolveThreadState(job, { found: true, runId: "", runStatus: "", threadStatus: "", lastMessage: "" });
    assert.strictEqual(empty.status, "working");
    const legacyIdle = Edit.resolveThreadState(job, { found: true, runId: "", runStatus: "", threadStatus: "idle", lastMessage: "" });
    assert.strictEqual(legacyIdle.status, "working");
    const stale = Edit.resolveThreadState(job, { found: true, runId: "run:0", runStatus: "completed", runRequestedAt: 1000, lastMessage: "Old reply" });
    assert.strictEqual(stale.status, "working");
    const fresh = Edit.resolveThreadState(job, { found: true, runId: "run:1", runStatus: "completed", runRequestedAt: 10500, lastMessage: "Updated the clock." });
    assert.strictEqual(fresh.status, "done");
});

test("every other end state of a run fails the job", () => {
    const job = { threadId: "t1", status: "working", startedAt: 10000 };
    for (const runStatus of ["interrupted", "cancelled"]) {
        const ended = Edit.resolveThreadState(job, { found: true, runId: "run:1", runStatus: runStatus, runRequestedAt: 10500, lastMessage: "" });
        assert.strictEqual(ended.status, "failed", runStatus);
        assert.ok(ended.error.includes(runStatus), runStatus);
    }
    for (const runStatus of ["running", "queued", "starting", "preparing", "something-new"])
        assert.strictEqual(Edit.resolveThreadState(job, { found: true, runId: "run:1", runStatus: runStatus, runCompletedAt: 0 }).status, "working", runStatus);
    assert.strictEqual(Edit.resolveThreadState(job, { found: true, runId: "run:1", runStatus: "something-new", runCompletedAt: 11000 }).status, "failed");
});

test("a thread that disappears fails the job after a grace period", () => {
    const job = { threadId: "t1", status: "working", startedAt: 10000 };
    assert.strictEqual(Edit.resolveThreadState(job, { found: false }, 20000), job);
    assert.strictEqual(Edit.resolveThreadState(job, { found: false }, 10000 + 130000).status, "failed");
    assert.strictEqual(Edit.resolveThreadState(job, { found: false }), job);
});

test("a prompt is kept until its edit starts and comes back when the edit fails", () => {
    const job = { widgetKey: "weather", mode: "options", feedback: "Make it bigger" };
    const typed = Edit.withDraft({}, "weather/options", "Make it bigger ");
    assert.deepStrictEqual(Edit.dropSentDraft(typed, job), {});
    assert.deepStrictEqual(Edit.returnDraft({}, job), { "weather/options": "Make it bigger" });
    assert.strictEqual(Edit.returnDraft(typed, job), typed);
    const newer = { "weather/options": "And bold" };
    assert.strictEqual(Edit.dropSentDraft(newer, job), newer);
    assert.deepStrictEqual(Edit.returnDraft(newer, job), { "weather/options": "Make it bigger\n\nAnd bold" });
    assert.deepStrictEqual(Edit.returnDraft({ "weather/options": "Make it bigger than the clock" }, job), { "weather/options": "Make it bigger\n\nMake it bigger than the clock" });
    assert.deepStrictEqual(Edit.forgetDrafts({ "blank-1/widget": "A", "blank-1/options": "B", "blank-2/widget": "C" }, "blank-1"), { "blank-2/widget": "C" });
    assert.deepStrictEqual(Edit.returnDraft({}, { widgetKey: "__create__1", mode: "create", feedback: "A timer" }), { create: "A timer" });
});

test("saved prompts survive a round trip and a damaged file", () => {
    assert.deepStrictEqual(Edit.parseDrafts('{"clock/widget":"Bold","x":3,"y":" "}'), { "clock/widget": "Bold" });
    for (const raw of ["", "{", "null", "[]"])
        assert.deepStrictEqual(Edit.parseDrafts(raw), {});
});
