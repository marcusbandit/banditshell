.pragma library

var WIDGETS = {
    clock: {
        label: "Clock",
        files: [
            "modules/desktop/ClockWidget.qml",
            "modules/desktop/MonthGrid.qml",
            "modules/desktop/month.js",
            "modules/desktop/Backdrop.qml",
            "modules/desktop/backdrop.js"
        ]
    },
    weather: {
        label: "Weather",
        files: [
            "modules/desktop/WeatherWidget.qml",
            "modules/desktop/WeatherIcon.qml",
            "modules/desktop/weather-facts.js",
            "modules/desktop/weather-icon.js",
            "services/Weather.qml",
            "services/weather.js"
        ]
    },
    media: {
        label: "Now playing",
        files: [
            "modules/desktop/MediaWidget.qml",
            "modules/desktop/media-face.js",
            "services/Media.qml",
            "services/Lyrics.qml"
        ]
    },
    system: {
        label: "System",
        files: [
            "modules/desktop/SystemWidget.qml",
            "modules/desktop/load.js"
        ]
    },
    limits: {
        label: "AI limits",
        files: [
            "modules/desktop/AgentLimitsWidget.qml",
            "services/AgentLimits.qml",
            "services/agent-limits.js",
            "scripts/agent-limits.py"
        ]
    },
    builds: {
        label: "Build queue",
        files: [
            "modules/desktop/BuildQueueWidget.qml",
            "services/BuildQueue.qml",
            "services/build-queue.js",
            "services/build-queue-threads.js",
            "scripts/build-queue-threads.py"
        ]
    },
    actions: {
        label: "GitHub Actions",
        files: [
            "modules/desktop/ActionRunsWidget.qml",
            "services/ActionRuns.qml",
            "services/action-runs.js",
            "scripts/action-runs.sh"
        ]
    },
    reminders: {
        label: "Reminders",
        files: [
            "modules/desktop/RemindersWidget.qml",
            "services/Reminders.qml",
            "services/reminders.js"
        ]
    }
};

function widgetMeta(key, overrideLabel, overrideFiles) {
    const id = String(key || "").trim();
    const known = WIDGETS[id] || null;
    const fallbackLabel = id ? id.charAt(0).toUpperCase() + id.slice(1) : "Widget";
    const label = String(overrideLabel || "").trim() || (known ? known.label : fallbackLabel);
    const files = Array.isArray(overrideFiles) && overrideFiles.length > 0
        ? overrideFiles.map(String).filter(Boolean)
        : (known ? known.files.slice() : []);
    return { key: id, label, files };
}

function modelLabel(model) {
    const raw = String(model || "").trim();
    if (!raw)
        return "";
    const slug = raw.replace(/^claude-/i, "");
    const parts = slug.split("-").filter(Boolean);
    const out = [];
    for (let i = 0; i < parts.length; i++) {
        const part = parts[i];
        if (/^\d+$/.test(part) && i + 1 < parts.length && /^\d+$/.test(parts[i + 1])) {
            out.push(`${part}.${parts[i + 1]}`);
            i++;
        } else if (/^\d+$/.test(part)) {
            out.push(part);
        } else {
            out.push(part.charAt(0).toUpperCase() + part.slice(1));
        }
    }
    return out.join(" ");
}

function modelSummary(model, effort) {
    const name = modelLabel(model);
    const level = String(effort || "").trim().replace(/^[^=]+=/, "");
    if (!name)
        return level;
    return level ? `${name} · ${level}` : name;
}

function claudeFamily(model) {
    const raw = String(model || "").trim().toLowerCase();
    const match = raw.match(/^(?:claude-)?(opus|sonnet|haiku|fable)(?:-[\d-]+)?$/);
    return match ? match[1] : "";
}

function claudeVersion(model) {
    return String(model).split("-").filter(p => /^\d{1,3}$/.test(p)).map(Number);
}

function newestModel(model, available) {
    const family = claudeFamily(model);
    if (!family)
        return String(model || "").trim();
    let best = "";
    let bestVersion = [];
    for (const slug of Array.isArray(available) ? available : []) {
        const name = String(slug || "").trim();
        if (claudeFamily(name) !== family || !/^claude-/i.test(name))
            continue;
        const version = claudeVersion(name);
        let newer = !best;
        for (let i = 0; !newer && i < Math.max(version.length, bestVersion.length); i++) {
            const a = version[i] ?? 0, b = bestVersion[i] ?? 0;
            if (a !== b) {
                newer = a > b;
                break;
            }
        }
        if (newer) {
            best = name;
            bestVersion = version;
        }
    }
    return best || String(model || "").trim();
}

function currentModels(raw) {
    try {
        const data = JSON.parse(String(raw || ""));
        const models = data?.manifest?.currentModels ?? data?.currentModels;
        return models && typeof models === "object" ? models : {};
    } catch (e) {
        return {};
    }
}

function targets(editCfg, available) {
    const cfg = editCfg && typeof editCfg === "object" ? editCfg : {};
    const models = available && typeof available === "object" ? available : {};
    const specs = [
        {
            id: "claude",
            name: "Claude",
            action: "Edit with Claude",
            provider: String(cfg.claudeProvider || "claudeAgent").trim(),
            model: newestModel(cfg.claudeModel, models[String(cfg.claudeProvider || "claudeAgent").trim()]),
            effort: String(cfg.claudeEffort || "").trim()
        },
        {
            id: "gemini",
            name: "Gemini",
            action: "Edit with Gemini",
            provider: String(cfg.geminiProvider || "antigravity").trim(),
            model: String(cfg.geminiModel || "").trim(),
            effort: String(cfg.geminiEffort || "").trim()
        }
    ];
    return specs.filter(s => s.model !== "").map(s => Object.assign({}, s, {
        detail: modelSummary(s.model, s.effort)
    }));
}

function mender(list) {
    const target = (list || []).find(t => t.id === "claude") || (list || [])[0];
    return target ? { provider: target.provider, model: target.model, option: optionFlag(target.provider, target.effort) } : {};
}

function optionFlag(provider, effort) {
    const raw = String(effort || "").trim();
    if (!raw)
        return "";
    if (raw.includes("="))
        return raw;
    const p = String(provider || "").trim().toLowerCase();
    if (p === "antigravity")
        return `thought_level=${raw}`;
    if (p === "codex")
        return `reasoningEffort=${raw}`;
    if (p === "opencode")
        return `variant=${raw}`;
    return `effort=${raw}`;
}

function shorten(text, limit) {
    const first = String(text || "").trim().split(/\r?\n/)[0].replace(/\s+/g, " ").trim();
    const max = limit || 56;
    if (first.length <= max)
        return first;
    return first.slice(0, max - 1).replace(/\s+$/, "") + "…";
}

function threadTitle(context, feedback, mode) {
    const summary = shorten(feedback, 44);
    if (mode === "create" || context?.isBlank)
        return summary ? `Create desktop widget: ${summary}` : "Create desktop widget";
    const label = context?.label || "Widget";
    const noun = mode === "options" ? "widget settings" : "widget";
    return summary ? `Edit ${label} ${noun}: ${summary}` : `Edit ${label} ${noun}`;
}

function screenshotPathFor(cacheDir, key, stamp) {
    const dir = String(cacheDir || "").trim().replace(/\/+$/, "");
    const safe = String(key || "widget").trim().replace(/[^a-z0-9_-]/gi, "_") || "widget";
    const ts = stamp || Date.now();
    return `${dir}/${safe}-${ts}.png`;
}

function optionsPayload(context) {
    const meta = widgetMeta(context?.key, context?.label, context?.files);
    const out = {
        key: meta.key,
        label: meta.label,
        clearAtRest: !!context?.clearAtRest,
        chosen: context?.chosen && typeof context.chosen === "object" ? context.chosen : {}
    };
    if (context?.sizes && typeof context.sizes === "object" && Object.keys(context.sizes).length > 0)
        out.sizes = context.sizes;
    if (context?.cells)
        out.cells = context.cells;
    if (Array.isArray(context?.optionDefs) && context.optionDefs.length > 0)
        out.declaredOptions = context.optionDefs;
    if (Array.isArray(context?.situations) && context.situations.length > 0)
        out.situations = context.situations;
    if (Array.isArray(context?.forms) && context.forms.length > 0)
        out.forms = context.forms.slice();
    if (context?.data !== undefined && context?.data !== null)
        out.data = context.data;
    return out;
}

function optionsSummary(context) {
    const defs = Array.isArray(context?.optionDefs) ? context.optionDefs.filter(o => o && o.kind && o.kind !== "separator") : [];
    const sits = Array.isArray(context?.situations) ? context.situations.length : 0;
    const parts = [];
    if (defs.length > 0)
        parts.push(`${defs.length} option${defs.length === 1 ? "" : "s"}`);
    if (sits > 0)
        parts.push(`${sits} state${sits === 1 ? "" : "s"}`);
    return parts.join(" · ");
}

function optionsTooltip(context) {
    const defs = Array.isArray(context?.optionDefs) ? context.optionDefs.filter(o => o && o.kind && o.kind !== "separator") : [];
    const lines = [`Widget: ${context?.label || "Widget"}`];
    if (defs.length > 0) {
        const names = defs.slice(0, 5).map(d => d.label || d.key).filter(Boolean);
        lines.push(`Options: ${names.join(", ")}${defs.length > 5 ? ` (+${defs.length - 5})` : ""}`);
    } else {
        lines.push("No custom options declared yet");
    }
    lines.push(`Hide background: ${context?.clearAtRest ? "on" : "off"}`);
    return lines.join("\n");
}

function statePayload(context) {
    const meta = widgetMeta(context?.key, context?.label, context?.files);
    const out = {
        key: meta.key,
        label: meta.label
    };
    if (context?.form)
        out.form = String(context.form);
    if (context?.cells)
        out.cells = context.cells;
    if (context?.rest)
        out.rest = String(context.rest);
    if (context?.restCells)
        out.restCells = context.restCells;
    if (context?.opens)
        out.opens = String(context.opens);
    if (typeof context?.expanded === "boolean")
        out.expanded = context.expanded;
    if (Array.isArray(context?.forms) && context.forms.length > 0)
        out.forms = context.forms.slice();
    if (context?.situation)
        out.situation = String(context.situation);
    if (context?.sizes && typeof context.sizes === "object" && Object.keys(context.sizes).length > 0)
        out.sizes = context.sizes;
    if (typeof context?.clearAtRest === "boolean")
        out.clearAtRest = context.clearAtRest;
    if (context?.chosen && typeof context.chosen === "object" && Object.keys(context.chosen).length > 0)
        out.options = context.chosen;
    if (context?.output)
        out.output = String(context.output);
    if (context?.pixels)
        out.pixels = context.pixels;
    if (context?.grid)
        out.grid = context.grid;
    if (context?.placement)
        out.placement = context.placement;
    if (context?.data !== undefined && context?.data !== null)
        out.data = context.data;
    return out;
}

function stateSummary(context) {
    const parts = [];
    if (context?.form)
        parts.push(String(context.form));
    if (context?.cells?.cols && context?.cells?.rows)
        parts.push(`${context.cells.cols} × ${context.cells.rows}`);
    else if (context?.situation)
        parts.push(String(context.situation));
    return parts.join(" · ");
}

function stateTooltip(context) {
    const lines = [];
    if (context?.form) {
        const dims = [];
        if (context?.cells?.cols && context?.cells?.rows)
            dims.push(`${context.cells.cols} × ${context.cells.rows}`);
        if (context?.pixels?.width && context?.pixels?.height)
            dims.push(`${context.pixels.width} × ${context.pixels.height} px`);
        lines.push(`Size: ${context.form}${dims.length ? ` (${dims.join(" · ")})` : ""}${context.expanded ? " · expanded" : ""}`);
    }
    if (context?.rest)
        lines.push(`Rest: ${context.rest}${context.opens ? ` · opens: ${context.opens}` : ""}`);
    if (context?.situation)
        lines.push(`State: ${context.situation}`);
    if (typeof context?.clearAtRest === "boolean")
        lines.push(`Hide background: ${context.clearAtRest ? "on" : "off"}`);
    if (context?.chosen && typeof context.chosen === "object") {
        const keys = Object.keys(context.chosen);
        if (keys.length > 0)
            lines.push(`Options: ${keys.length} saved`);
    }
    if (context?.data !== undefined && context?.data !== null)
        lines.push("Live widget data attached");
    return lines.join("\n");
}

function buildPrompt(context, feedback, attachments) {
    const mode = attachments?.mode === "options" ? "options" : attachments?.mode === "create" ? "create" : "widget";
    const isBlank = !!context?.isBlank || !!context?.data?.blank;
    const shot = String(attachments?.screenshotPath || "").trim();
    const includeState = attachments?.includeState !== false;

    if (mode === "create") {
        const lines = [
            "Create a new desktop widget in Banditshell based on the user's description below.",
            "",
            "User request:",
            String(feedback || "").trim()
        ];
        if (includeState && context) {
            lines.push(
                "",
                "Desktop placement and grid context:",
                "```json",
                JSON.stringify(context, null, 2),
                "```"
            );
        }
        lines.push(
            "",
            "Banditshell desktop widget conventions:",
            "- Create `modules/desktop/<Name>Widget.qml` extending `DeskWidget` (default width 15 grid cells via `cellsWide(...)` / `cellsTall(...)`, clear glass, `small`/`medium`/`large` forms, optional `inspectData()`).",
            "- Wire the new widget into `modules/desktop/DesktopWidgets.qml`, add its toggle default in `config/Config.qml` under `widgets`, and expose it in `modules/settings/catalogue.js` and `modules/settings/SettingsState.qml`.",
            "- If a new service or script is needed, register its ownership in `modules/desktop/module.json` (or a dedicated layer-2 package manifest), run `scripts/qmldirs.sh`, and regenerate `docs/architecture/dependency-graph.md` if manifests changed.",
            "- Follow `CLAUDE.md` (no code comments) and `docs/architecture/desktop-widgets.md`."
        );
        return lines.concat(finishRules(attachments), FULL_SEND).join("\n") + "\n";
    }

    const meta = widgetMeta(context?.key, context?.label, context?.files);
    const lines = [
        isBlank
            ? `Build a new desktop widget in Banditshell to replace the blank placeholder widget "${meta.key}" (${context?.cells ? `${context.cells.cols} × ${context.cells.rows} cells` : "custom size"}) based on the user's feedback below.`
            : mode === "options"
                ? `Edit the widget settings (Widget options) for the desktop widget "${meta.label}" (key: "${meta.key}") in Banditshell based on the user's feedback below.`
                : `Edit the desktop widget "${meta.label}" (key: "${meta.key}") in Banditshell based on the user's feedback below.`,
        "",
        "User feedback:",
        String(feedback || "").trim()
    ];
    if (shot) {
        lines.push(
            "",
            mode === "options"
                ? "Attached screenshot of the current widget settings panel (inspect this image first):"
                : "Attached screenshot of the current widget (inspect this image first):",
            `- ${shot}`
        );
    }
    if (includeState) {
        lines.push(
            "",
            mode === "options" ? "Attached current widget settings schema and values:" : "Attached current widget state:",
            "```json",
            JSON.stringify(mode === "options" ? optionsPayload(context) : statePayload(context), null, 2),
            "```"
        );
    } else {
        lines.push("", `Target widget: ${meta.label} (${meta.key})`);
    }
    if (meta.files.length > 0) {
        lines.push("", "Widget files:");
        for (const file of meta.files)
            lines.push(`- ${file}`);
    }
    if (isBlank) {
        lines.push(
            "",
            "Banditshell desktop widget conventions:",
            "- Create `modules/desktop/<Name>Widget.qml` extending `DeskWidget` sized to match the blank placeholder's exact grid cells (`cells.cols` × `cells.rows`) for its default resting form, plus appropriate small/medium/large forms and `inspectData()`.",
            "- Wire it into `modules/desktop/DesktopWidgets.qml`, `config/Config.qml` (`widgets`), `modules/settings/catalogue.js`, `modules/settings/SettingsState.qml`, and `modules/desktop/module.json`, then run `scripts/qmldirs.sh`."
        );
    } else if (mode === "options") {
        lines.push(
            "",
            "Widget options reference:",
            "- modules/desktop/WidgetOptions.qml (shared options renderer; only touch if a new control kind is genuinely needed)",
            "- services/widget-options.js (shared option resolution helpers)"
        );
    }
    lines.push(
        "",
        "Scope rules:",
        isBlank
            ? "- Only add this new widget and its required wiring; do not modify existing unrelated desktop widgets."
            : mode === "options"
                ? `- Focus on adding or updating the "${meta.label}" widget's own declared options and how "${meta.label}" uses them.`
                : `- Only modify the "${meta.label}" widget (its files listed above and its direct tests if needed).`,
        isBlank
            ? "- Keep the placeholder's exact grid dimensions (`cells.cols` × `cells.rows`) as the default form size."
            : mode === "options"
                ? "- Do not change any other desktop widget or unrelated parts of the shell. Only modify WidgetOptions.qml or services/widget-options.js if the requested setting cannot be expressed with existing toggle, choice, or grid option rows."
                : "- Do not change any other desktop widget, shared desktop container/menu files (DeskWidget.qml, DesktopWidgets.qml, WidgetOptions.qml, WidgetEditPrompt.qml, WidgetQuestionPrompt.qml, SizePicker.qml, placement.js), or unrelated parts of the shell unless strictly required."
    );
    return lines.concat(finishRules(attachments), FULL_SEND).join("\n") + "\n";
}

var FULL_SEND = [
    "",
    "Full send. Use the `full-send` skill if you have it, before you start: finish and prove the whole change unattended.",
    "The rules above replace its steps for branches, pull requests, merging and reporting, and its step for asking the user. If something blocks you, take the best option yourself and carry on."
];

function finishRules(attachments) {
    const heading = "How to finish (the owner's standing instruction for widget edits; it overrides every CLAUDE.md and rules file on issues, branches, worktrees, commits, pull requests, trying changes and reporting):";
    const settle = "- Your last tool call, always, is the T3 Code tool `t3_thread_organize` with `{\"action\": \"settle\"}` (load it with tool search if it is deferred).";
    const editDir = String(attachments?.editDir || "").trim();
    if (editDir) {
        return [
            "",
            heading,
            `- Work only in \`${editDir}\`. It is this edit's own copy of the newest Banditshell, and every path above is relative to it. Read and change files there and nowhere else, whatever folder you started in.`,
            "- The desktop follows that folder by itself: every save that loads shows up on the live desktop within seconds. When you stop, a script commits the change, opens the pull request and merges it into main.",
            "- So do not commit, push, branch, stash, open a pull request or issue, run `banditshell dev try` or restart the shell, and leave `docs/whats-new.json` alone.",
            `- After the last edit, run \`${attachments.checkCommand}\` and fix what it reports until it prints \`ok\`. Update the tests about what you changed when they no longer fit.`,
            "- The change becomes public. Keep everything from the owner's life out of the code, the tests and your reply: nothing from the attached data or screenshot, no names, places, addresses, hosts or paths.",
            "- The user never reads this thread. Never ask a question, offer options or give them a command to run: choose the best reading of the feedback and complete it.",
            `${settle} Then reply with one plain sentence of at most 70 characters that says what is different on the widget now.`
        ];
    }
    const dir = String(attachments?.liveDir || "").trim() || ".";
    return [
        "",
        heading,
        `- Edit the files directly in \`${dir}\`, the folder the live desktop runs from. It reloads on save, so a saved edit is an applied edit.`,
        "- Do not create a branch, worktree, commit, push, pull request or issue. Do not run `banditshell dev try`, `git checkout`, `git stash` or restart the shell. Keep every other uncommitted change in that folder exactly as it is.",
        "- Create new files and run `scripts/qmldirs.sh` before editing the file that uses them, so no reload sees a missing type.",
        `- After the last edit, run \`qs log -p ${dir} -t 400 | grep -v ScreencopyView | tail -40\` and fix any error your change caused. Never leave the shell failing to load: if you cannot fix it, undo your own edits.`,
        "- The user never reads this thread. Never ask a question, offer options or give them a command to run: choose the best reading of the feedback and complete it.",
        `${settle} Then reply with one short sentence saying what changed.`
    ];
}

function startRequest(job, shellDir, mender) {
    const prompt = where => buildPrompt(job.promptContext, job.feedback, Object.assign({}, job.attachments, where));
    return {
        live: shellDir,
        key: job.context.key,
        label: job.context.label,
        mode: job.mode,
        feedback: job.feedback,
        mender: mender,
        command: buildCommand("@PROJECT@", job.target, job.title),
        prompt: prompt({ editDir: "@EDIT_DIR@", checkCommand: "@EDIT_CHECK@" }),
        livePrompt: prompt({ liveDir: shellDir })
    };
}

function buildSendCommand(threadId) {
    return ["t3", "thread", "send", "--json", String(threadId || ""), "-"];
}

function buildSettleCommand(threadId) {
    return ["t3", "thread", "send", "--json", String(threadId || ""), "Call the T3 Code tool t3_thread_organize with {\"action\": \"settle\"} now, do nothing else, and reply \"Done\"."];
}

function parseQuestions(text) {
    const raw = String(text || "").replace(/\r\n/g, "\n").trim();
    if (!raw)
        return [];
    const heading = /(?:^|\n)#{0,3}\s*questions\s*:?\s*\n([\s\S]+)$/i.exec(raw);
    const body = heading ? heading[1].trim() : raw;
    const lines = body.split("\n");
    const items = [];
    let current = null;
    for (let i = 0; i < lines.length; i++) {
        const line = lines[i];
        const trimmed = line.trim();
        if (!trimmed)
            continue;
        const numbered = /^(?:\d+[.)]|Q\d+[.:)])\s+(.+)$/i.exec(trimmed);
        if (numbered) {
            if (current)
                items.push(current);
            current = {
                question: numbered[1].trim().replace(/^\*\*|\*\*$/g, ""),
                header: "",
                multiSelect: false,
                options: []
            };
            continue;
        }
        const bullet = /^[-*•]\s+(.+)$/.exec(trimmed);
        if (bullet && current) {
            const optText = bullet[1].trim();
            if (optText.length <= 120)
                current.options.push({ label: optText.replace(/^\*\*|\*\*$/g, ""), description: "" });
            continue;
        }
        if (heading && !current && /\?\s*$/.test(trimmed)) {
            items.push({ question: trimmed, header: "", multiSelect: false, options: [] });
        }
    }
    if (current)
        items.push(current);
    const questionItems = items.filter(it => heading || /\?/.test(it.question));
    if (questionItems.length > 0)
        return questionItems;
    const tail = raw.split("\n").map(l => l.trim()).filter(Boolean).slice(-6);
    const direct = [];
    for (let i = 0; i < tail.length; i++) {
        const line = tail[i];
        if (/\?\s*$/.test(line) && !/^[-*>`#]/.test(line) && line.length <= 260)
            direct.push({ question: line.replace(/^\*\*|\*\*$/g, ""), header: "", multiSelect: false, options: [] });
    }
    return direct;
}

function formatAnswers(questions, answers) {
    const qs = Array.isArray(questions) ? questions : [];
    const ans = Array.isArray(answers) ? answers : [];
    if (qs.length === 0) {
        const only = String(ans[0] || "").trim();
        return only ? [only].concat(FULL_SEND).join("\n") + "\n" : "\n";
    }
    const lines = ["Answers to your questions:", ""];
    for (let i = 0; i < qs.length; i++) {
        const q = String(qs[i]?.question || `Question ${i + 1}`).trim();
        const a = String(ans[i] || "").trim();
        if (!a)
            continue;
        lines.push(`${i + 1}. ${q}`);
        lines.push(`Answer: ${a}`);
        lines.push("");
    }
    lines.push("Please proceed and implement the requested widget change now.");
    return lines.concat(FULL_SEND).join("\n") + "\n";
}

var ENDED_RUN_STATUSES = ["completed", "failed", "error", "interrupted", "cancelled"];
var GONE_THREAD_GRACE_MS = 120000;

function draftKey(key, mode) {
    return mode === "create" ? "create" : `${key}/${mode || "widget"}`;
}

function withDraft(drafts, key, text) {
    const next = Object.assign({}, drafts);
    if (String(text || "").trim())
        next[key] = String(text);
    else
        delete next[key];
    return next;
}

function returnDraft(drafts, job) {
    const key = draftKey(job?.widgetKey, job?.mode);
    const sent = String(job?.feedback || "").trim();
    const typed = String(drafts?.[key] || "").trim();
    if (!sent || `\n\n${typed}\n\n`.includes(`\n\n${sent}\n\n`))
        return drafts;
    return withDraft(drafts, key, typed ? `${sent}\n\n${typed}` : sent);
}

function dropSentDraft(drafts, job) {
    const key = draftKey(job?.widgetKey, job?.mode);
    const typed = String(drafts?.[key] || "").trim();
    return typed && typed === String(job?.feedback || "").trim() ? withDraft(drafts, key, "") : drafts;
}

function forgetDrafts(drafts, key) {
    return withDraft(withDraft(drafts, draftKey(key, "widget"), ""), draftKey(key, "options"), "");
}

function parseDrafts(raw) {
    const out = {};
    try {
        const parsed = JSON.parse(raw);
        for (const key of Object.keys(parsed)) {
            if (typeof parsed[key] === "string" && parsed[key].trim())
                out[key] = parsed[key];
        }
    } catch (e) {}
    return out;
}

function resolveThreadState(job, polled, now) {
    if (!job)
        return null;
    if (!polled)
        return job;
    if (!polled.found) {
        const tracked = job.status === "working" || job.status === "question";
        if (tracked && job.threadId && now > 0 && job.startedAt > 0 && now - job.startedAt > GONE_THREAD_GRACE_MS) {
            return Object.assign({}, job, {
                status: "failed",
                blockingRequest: false,
                questions: [],
                error: "The edit thread is gone from T3 Code",
                finishedAt: job.finishedAt || now
            });
        }
        return job;
    }
    const runStatus = String(polled.runStatus || polled.threadStatus || "");
    const runId = String(polled.runId || "");
    const waitingForNext = !!job.awaitingRunAfter && runId === job.awaitingRunAfter && runStatus !== "running";
    if (waitingForNext)
        return job;
    const nextBase = Object.assign({}, job, {
        link: polled.link || job.link || "",
        runId: runId || job.runId || "",
        settled: !!polled.settled,
        awaitingRunAfter: runId && runId !== job.awaitingRunAfter ? "" : job.awaitingRunAfter
    });
    if (polled.blockingRequest) {
        const qs = Array.isArray(polled.toolQuestions) && polled.toolQuestions.length > 0
            ? polled.toolQuestions
            : parseQuestions(polled.lastMessage);
        return Object.assign({}, nextBase, {
            status: "question",
            blockingRequest: true,
            questions: qs,
            lastMessage: polled.lastMessage || ""
        });
    }
    const runAt = Number(polled.runRequestedAt || 0);
    const freshRun = runId !== "" && runStatus !== "" && !(runAt > 0 && job.startedAt > 0 && runAt < job.startedAt - 2000);
    const ended = Number(polled.runCompletedAt || 0) > 0 || ENDED_RUN_STATUSES.includes(runStatus);
    if (!freshRun || !ended) {
        return Object.assign({}, nextBase, {
            status: "working",
            blockingRequest: false,
            questions: [],
            error: ""
        });
    }
    if (runStatus === "completed") {
        const msg = String(polled.lastMessage || "");
        const qs = job.create ? [] : parseQuestions(msg);
        if (qs.length > 0) {
            return Object.assign({}, nextBase, {
                status: "question",
                blockingRequest: false,
                questions: qs,
                lastMessage: msg
            });
        }
        return Object.assign({}, nextBase, {
            status: "done",
            blockingRequest: false,
            questions: [],
            lastMessage: msg,
            finishedAt: job.finishedAt || Date.now()
        });
    }
    const crashed = runStatus === "failed" || runStatus === "error";
    return Object.assign({}, nextBase, {
        status: "failed",
        blockingRequest: false,
        questions: [],
        error: crashed ? polled.lastMessage || "The edit run failed" : `The edit run was ${runStatus}`,
        finishedAt: job.finishedAt || Date.now()
    });
}

var REPAIR_MS = 1800000;

function awaitRepair(updated, now) {
    if (!updated?.editId || updated.status !== "failed" || updated.error === "The edit run was cancelled")
        return updated;
    if (now - updated.startedAt > REPAIR_MS)
        return null;
    return Object.assign({}, updated, { status: "working", error: "", finishedAt: 0 });
}

function applyLaunchResult(job, token, result, now) {
    if (!job || (job.token || "") !== (token || ""))
        return job;
    if (result?.ok && result.threadId) {
        return Object.assign({}, job, {
            threadId: result.threadId,
            editId: result.editId || "",
            link: result.link || ""
        });
    }
    return Object.assign({}, job, {
        status: "failed",
        blockingRequest: false,
        questions: [],
        error: result?.error || "T3 Code did not return a thread",
        finishedAt: now || Date.now()
    });
}

function leavesTracking(job) {
    return !!job?.create && (job.status === "question" || job.status === "failed");
}

function buildCommand(projectPath, target, title) {
    const cmd = ["t3", "thread", "start", "--json"];
    if (title)
        cmd.push("--title", String(title));
    if (target?.provider && target?.model) {
        cmd.push("--provider", String(target.provider));
        cmd.push("--model", String(target.model));
        const opt = optionFlag(target.provider, target.effort);
        if (opt)
            cmd.push("--option", opt);
    } else if (target?.model) {
        cmd.push("--model", String(target.model));
    }
    cmd.push(String(projectPath || "."), "-");
    return cmd;
}

function failureReason(text) {
    const lines = String(text || "").split("\n").filter(line => line.trim() && !/^\s+at\s/.test(line));
    return lines.join("\n").trim().replace(/^\[[\d:.]+\]\s+[A-Z]+\s+\(#\d+\):\s*/, "").replace(/^\w*Error:\s*/, "");
}

function parseLaunchResult(stdout, stderr, exitCode) {
    const out = String(stdout || "").trim();
    const err = String(stderr || "").trim();
    if (exitCode !== 0)
        return { ok: false, threadId: "", link: "", error: failureReason(err) || failureReason(out) || `t3 exited with status ${exitCode}` };
    const missing = { ok: false, threadId: "", link: "", error: "T3 Code did not return a thread" };
    if (!out)
        return missing;
    let data = null;
    try {
        data = JSON.parse(out);
    } catch (e) {
        return Object.assign({}, missing, { error: `T3 Code answered: ${shorten(out, 120)}` });
    }
    const threadId = String(data?.threadId || data?.id || "");
    if (!threadId)
        return missing;
    return { ok: true, threadId: threadId, link: String(data?.link || ""), editId: String(data?.editId || ""), error: "" };
}
