pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "widget-edit.js" as Logic

Singleton {
    id: root

    readonly property var cfg: Config.values.widgets?.edit ?? ({})
    readonly property var targets: Logic.targets(root.cfg)
    readonly property bool available: root.hasT3 && root.targets.length > 0
    readonly property string cacheDir: `${Config.cacheDir}/widget-edit`
    readonly property string statePath: `${Config.stateDir}/widget-edits.json`
    readonly property string draftPath: `${Config.stateDir}/widget-drafts.json`
    readonly property string statusScript: `${Quickshell.shellDir}/scripts/widget-edit-status.py`
    readonly property string editScript: `${Quickshell.shellDir}/scripts/widget-edits.py`
    readonly property string toolPath: `${Quickshell.env("HOME")}/.local/bin:${Quickshell.env("HOME")}/.t3/bin:${Quickshell.env("PATH") ?? ""}`

    property string lastTarget: "claude"
    property var activeJobs: ({})
    property var drafts: ({})
    property bool draftsLoaded: false
    property bool stateLoaded: false
    property bool hasT3: false
    property int tokenCount: 0

    readonly property var trackedThreadIds: {
        const ids = [];
        for (const k of Object.keys(root.activeJobs)) {
            const j = root.activeJobs[k];
            if (j && j.threadId && (j.status === "working" || j.status === "question" || j.status === "done"))
                ids.push(j.threadId);
        }
        return ids;
    }
    readonly property bool needsPoll: root.trackedThreadIds.length > 0
    readonly property bool hasDoneJob: Object.keys(root.activeJobs).some(k => root.activeJobs[k]?.status === "done")

    Component.onCompleted: {
        root.runEdits(["resume"]);
        dirMaker.running = true;
        t3Finder.running = true;
    }

    function runEdits(args: var): void {
        Quickshell.execDetached({
            command: ["python3", "-B", root.editScript].concat(args),
            environment: {
                PATH: root.toolPath
            }
        });
    }

    function nextToken(): string {
        root.tokenCount += 1;
        return `${Date.now()}-${root.tokenCount}`;
    }

    function jobFor(key: string): var {
        return root.activeJobs[key] ?? null;
    }

    function setJob(key: string, job: var): void {
        const next = Object.assign({}, root.activeJobs);
        if (job)
            next[key] = job;
        else
            delete next[key];
        root.activeJobs = next;
        root.saveState();
    }

    function draftFor(key: string, mode: string): string {
        return root.drafts[Logic.draftKey(key, mode)] ?? "";
    }

    function setDraft(key: string, mode: string, text: string): void {
        if (root.draftFor(key, mode) !== text)
            root.replaceDrafts(Logic.withDraft(root.drafts, Logic.draftKey(key, mode), text));
    }

    function replaceDrafts(next: var): void {
        if (next === root.drafts)
            return;
        root.drafts = next;
        draftSaver.start();
    }

    function forgetWidget(key: string): void {
        root.dismissJob(key);
        root.replaceDrafts(Logic.forgetDrafts(root.drafts, key));
    }

    function dismissJob(key: string): void {
        if (!root.activeJobs[key])
            return;
        root.setJob(key, null);
    }

    function openThread(key: string): void {
        const job = root.activeJobs[key];
        if (job?.link)
            System.openWith(job.link);
    }

    function saveState(): void {
        if (!root.stateLoaded)
            return;
        const clean = {};
        for (const k of Object.keys(root.activeJobs)) {
            const j = root.activeJobs[k];
            if (j && j.threadId && (j.status === "working" || j.status === "question"))
                clean[k] = j;
        }
        stateStore.setText(JSON.stringify(clean, null, 2) + "\n");
    }

    function adoptState(raw: string): void {
        if (root.stateLoaded)
            return;
        root.stateLoaded = true;
        try {
            const parsed = JSON.parse(raw);
            if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
                const kept = {};
                const cutoff = Date.now() - 12 * 3600 * 1000;
                for (const k of Object.keys(parsed)) {
                    const j = parsed[k];
                    if (j && j.threadId && (j.status === "working" || j.status === "question") && (j.startedAt || 0) > cutoff)
                        kept[k] = j;
                }
                if (Object.keys(kept).length > 0) {
                    root.activeJobs = Object.assign({}, kept, root.activeJobs);
                    Qt.callLater(root.poll);
                }
            }
        } catch (e) {}
    }

    function saveGrab(grab: var, key: string): string {
        if (!grab)
            return "";
        const target = Logic.screenshotPathFor(root.cacheDir, key, Date.now());
        return grab.saveToFile(Qt.resolvedUrl(`file://${target}`)) ? target : "";
    }

    function stateSummary(context: var): string {
        return Logic.stateSummary(context);
    }

    function stateTooltip(context: var): string {
        return Logic.stateTooltip(context);
    }

    function optionsSummary(context: var): string {
        return Logic.optionsSummary(context);
    }

    function optionsTooltip(context: var): string {
        return Logic.optionsTooltip(context);
    }

    function metaFor(widget: Item): var {
        return Logic.widgetMeta(widget?.key ?? "", widget?.editLabel ?? "", widget?.editFiles ?? []);
    }

    function cellsOf(box: var, grid: var): var {
        if (!box || !grid || !(grid.px > 0) || !(grid.py > 0))
            return null;
        return {
            cols: Math.max(1, Math.round((box.width + grid.gap) / grid.px)),
            rows: Math.max(1, Math.round((box.height + grid.gap) / grid.py))
        };
    }

    function snapshot(widget: Item): var {
        if (!widget)
            return null;
        const meta = root.metaFor(widget);
        const grid = widget.grid ?? null;
        const box = widget.box ?? null;
        const restBox = widget.restBox ?? null;
        const area = widget.area ?? null;
        const sizes = {};
        const sits = widget.situations ?? [];
        if (sits.length > 0) {
            for (let i = 0; i < sits.length; i++) {
                const s = sits[i];
                if (s && s.key)
                    sizes[s.key] = widget.restIn(s.key);
            }
        } else {
            sizes["default"] = widget.rest ?? "";
        }
        let liveData = null;
        try {
            if (typeof widget.inspectData === "function")
                liveData = widget.inspectData();
        } catch (e) {}
        return {
            key: meta.key,
            label: meta.label,
            files: meta.files,
            isBlank: !!widget.isBlank,
            form: widget.form ?? "",
            rest: widget.rest ?? "",
            opens: widget.opens ?? "",
            expanded: !!widget.expanded,
            forms: widget.forms ?? [],
            situation: widget.situation ?? "",
            situations: sits,
            sizes: sizes,
            optionDefs: widget.options ?? [],
            clearAtRest: !!widget.clearAtRest,
            chosen: widget.chosen ?? ({}),
            output: widget.output ?? "",
            cells: root.cellsOf(box, grid),
            restCells: root.cellsOf(restBox, grid),
            pixels: {
                x: Math.round(widget.x ?? 0),
                y: Math.round(widget.y ?? 0),
                width: Math.round(widget.width ?? 0),
                height: Math.round(widget.height ?? 0),
                shownWidth: Math.round(widget.shownWidth ?? 0),
                shownHeight: Math.round(widget.shownHeight ?? 0),
                boxWidth: Math.round(box?.width ?? 0),
                boxHeight: Math.round(box?.height ?? 0),
                restWidth: Math.round(restBox?.width ?? 0),
                restHeight: Math.round(restBox?.height ?? 0)
            },
            grid: grid ? {
                px: Math.round(grid.px * 100) / 100,
                py: Math.round(grid.py * 100) / 100,
                gap: Math.round(grid.gap * 100) / 100,
                areaWidth: Math.round(area?.width ?? 0),
                areaHeight: Math.round(area?.height ?? 0)
            } : null,
            placement: {
                side: widget.side ?? "",
                edge: widget.edge ?? "",
                home: widget.home ?? null,
                place: widget.place ?? null,
                shifted: widget.shifted ?? null
            },
            data: liveData
        };
    }

    function preferredTarget(): string {
        if (root.targets.some(t => t.id === root.lastTarget))
            return root.lastTarget;
        return root.targets.length > 0 ? root.targets[0].id : "";
    }

    function submit(widget: Item, targetId: string, feedback: string, attachments: var): bool {
        const text = String(feedback || "").trim();
        if (!widget || !text)
            return false;
        const target = root.targets.find(t => t.id === targetId) ?? root.targets[0] ?? null;
        if (!target)
            return false;
        root.lastTarget = target.id;
        const context = attachments?.snapshot ?? root.snapshot(widget);
        const key = context.key;
        const token = root.nextToken();
        root.setJob(key, {
            widgetKey: key,
            widgetLabel: context.label,
            token: token,
            threadId: "",
            link: "",
            targetId: target.id,
            targetName: target.name,
            targetDetail: target.detail,
            mode: attachments?.mode ?? "widget",
            feedback: text,
            status: "working",
            questions: [],
            blockingRequest: false,
            lastMessage: "",
            error: "",
            runId: "",
            awaitingRunAfter: "",
            startedAt: Date.now(),
            finishedAt: 0
        });
        const job = {
            context: context,
            mode: attachments?.mode ?? "widget",
            token: token,
            target: target,
            feedback: text,
            title: Logic.threadTitle(context, text, attachments?.mode),
            promptContext: context,
            attachments: attachments ?? ({})
        };
        root.openEdit(job);
        return true;
    }

    function submitCreate(targetId: string, feedback: string, createContext: var): bool {
        const text = String(feedback || "").trim();
        if (!text)
            return false;
        const target = root.targets.find(t => t.id === targetId) ?? root.targets[0] ?? null;
        if (!target)
            return false;
        root.lastTarget = target.id;
        const ctx = createContext ?? ({});
        const key = `__create__${Date.now()}`;
        const token = root.nextToken();
        const title = Logic.threadTitle(ctx, text, "create");
        root.setJob(key, {
            widgetKey: key,
            widgetLabel: "New widget",
            create: true,
            title: title,
            token: token,
            threadId: "",
            link: "",
            targetId: target.id,
            targetName: target.name,
            targetDetail: target.detail,
            mode: "create",
            feedback: text,
            status: "working",
            questions: [],
            blockingRequest: false,
            lastMessage: "",
            error: "",
            runId: "",
            awaitingRunAfter: "",
            startedAt: Date.now(),
            finishedAt: 0
        });
        const job = {
            context: {
                key: key,
                label: "New widget"
            },
            mode: "create",
            token: token,
            create: true,
            target: target,
            feedback: text,
            title: title,
            promptContext: ctx,
            attachments: {
                mode: "create",
                screenshotPath: "",
                includeState: true
            }
        };
        Notify.post({
            summary: `Creating widget with ${target.name}`,
            body: `${target.detail} - ${Logic.shorten(text, 64)}`,
            kind: "widgets"
        });
        root.openEdit(job);
        return true;
    }

    function answerQuestions(key: string, answers: var): bool {
        const job = root.activeJobs[key];
        if (!job || !job.threadId || job.blockingRequest)
            return false;
        const body = Logic.formatAnswers(job.questions, answers).trim();
        if (!body)
            return false;
        root.setJob(key, Object.assign({}, job, {
            status: "working",
            questions: [],
            blockingRequest: false,
            error: "",
            awaitingRunAfter: job.runId || ""
        }));
        const proc = replySender.createObject(root, {
            command: Logic.buildSendCommand(job.threadId),
            environment: {
                PATH: root.toolPath
            },
            input: body + "\n",
            widgetKey: key,
            widgetLabel: job.widgetLabel,
            token: job.token ?? ""
        });
        proc.running = true;
        return true;
    }

    function openEdit(job: var): void {
        const proc = opener.createObject(root, {
            command: ["python3", "-B", root.editScript, "begin"],
            environment: {
                PATH: root.toolPath
            },
            input: JSON.stringify({
                live: Quickshell.shellDir,
                key: job.context.key,
                label: job.context.label,
                mode: job.mode,
                feedback: job.feedback,
                mender: Logic.mender(root.targets)
            }),
            job: job
        });
        proc.running = true;
    }

    function launchFailed(key: string, label: string, token: string, sent: var, create: bool, error: string): void {
        const cur = root.activeJobs[key];
        const updated = Logic.applyLaunchResult(cur, token, {
            ok: false,
            error: error
        }, Date.now());
        root.replaceDrafts(Logic.returnDraft(root.drafts, sent));
        if (updated !== cur)
            root.setJob(key, Logic.leavesTracking(updated) ? null : updated);
        Notify.post({
            summary: create ? "Could not create the widget" : `Could not edit ${label}`,
            body: error,
            urgency: "critical",
            kind: "widgets"
        });
    }

    function launch(job: var, opened: var): void {
        const proc = launcher.createObject(root, {
            command: Logic.buildCommand(opened.project || Quickshell.shellDir, job.target, job.title),
            environment: {
                PATH: root.toolPath
            },
            input: Logic.buildPrompt(job.promptContext, job.feedback, Object.assign({}, job.attachments, {
                liveDir: Quickshell.shellDir,
                editDir: opened.dir ?? "",
                checkCommand: opened.check ?? ""
            })),
            editId: opened.id ?? "",
            widgetKey: job.context.key,
            widgetLabel: job.context.label,
            token: job.token,
            create: !!job.create,
            targetName: job.target.name,
            targetDetail: job.target.detail,
            shortText: Logic.shorten(job.feedback, 72),
            sent: {
                widgetKey: job.context.key,
                mode: job.mode,
                feedback: job.feedback
            }
        });
        proc.running = true;
    }

    function poll(): void {
        const ids = root.trackedThreadIds;
        if (!ids.length || statusPoller.running)
            return;
        statusPoller.command = ["python3", root.statusScript, JSON.stringify({
                threads: ids
            })];
        statusPoller.running = true;
    }

    function applyPoll(raw: string): void {
        let data = null;
        try {
            data = JSON.parse(raw);
        } catch (e) {
            return;
        }
        const byId = data?.threads;
        if (!byId || typeof byId !== "object")
            return;
        const next = Object.assign({}, root.activeJobs);
        const now = Date.now();
        let changed = false;
        for (const key of Object.keys(next)) {
            const cur = next[key];
            if (!cur || !cur.threadId || !byId[cur.threadId])
                continue;
            const updated = Logic.awaitRepair(Logic.resolveThreadState(cur, byId[cur.threadId], now), now);
            if (!updated) {
                delete next[key];
                changed = true;
                continue;
            }
            if (JSON.stringify(updated) !== JSON.stringify(cur)) {
                next[key] = updated;
                changed = true;
                if (updated.status === "failed")
                    root.replaceDrafts(Logic.returnDraft(root.drafts, updated));
                if (Logic.leavesTracking(updated)) {
                    delete next[key];
                    root.notifyCreateStopped(updated);
                } else if (cur.status !== "question" && updated.status === "question") {
                    const count = updated.questions.length;
                    Notify.post({
                        summary: `${updated.widgetLabel} has ${count > 1 ? `${count} questions` : "a question"}`,
                        body: "Click the ? badge on the widget to answer.",
                        kind: "widgets"
                    });
                } else if (cur.status === "working" && updated.status === "done") {
                    Notify.post({
                        summary: `${updated.widgetLabel} edit finished`,
                        body: updated.targetName ? `Completed with ${updated.targetName}` : "Applied",
                        kind: "widgets"
                    });
                } else if (cur.status === "working" && updated.status === "failed") {
                    Notify.post({
                        summary: `${updated.widgetLabel} edit failed`,
                        body: Logic.shorten(updated.error, 96),
                        urgency: "critical",
                        kind: "widgets"
                    });
                }
            }
        }
        if (changed) {
            root.activeJobs = next;
            root.saveState();
        }
    }

    function notifyCreateStopped(job: var): void {
        const asked = job.status === "question";
        Notify.post({
            summary: asked ? "New widget has a question" : "Could not create the widget",
            body: asked ? `Answer it in T3 Code: ${job.title || "New widget"}` : `See why in T3 Code: ${job.title || "New widget"}`,
            urgency: asked ? "normal" : "critical",
            kind: "widgets"
        });
    }

    function sweepDone(): void {
        const now = Date.now();
        const next = Object.assign({}, root.activeJobs);
        let changed = false;
        for (const key of Object.keys(next)) {
            const j = next[key];
            if (j?.status === "done" && j.finishedAt > 0 && now - j.finishedAt >= 6000) {
                if (!j.settled && j.threadId)
                    settler.createObject(root, {
                        command: Logic.buildSettleCommand(j.threadId),
                        environment: {
                            PATH: root.toolPath
                        },
                        running: true
                    });
                delete next[key];
                changed = true;
            }
        }
        if (changed)
            root.activeJobs = next;
    }

    Timer {
        interval: 2500
        repeat: true
        running: root.needsPoll
        onTriggered: root.poll()
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.hasDoneJob
        onTriggered: root.sweepDone()
    }

    FileView {
        id: stateStore

        path: root.statePath
        printErrors: false
        onLoaded: root.adoptState(text())
        onLoadFailed: root.stateLoaded = true
    }

    FileView {
        id: draftStore

        path: root.draftPath
        printErrors: false
        onLoaded: {
            if (root.draftsLoaded)
                return;
            root.draftsLoaded = true;
            root.drafts = Object.assign(Logic.parseDrafts(text()), root.drafts);
        }
        onLoadFailed: root.draftsLoaded = true
    }

    Timer {
        id: draftSaver

        interval: 300
        onTriggered: draftStore.setText(JSON.stringify(root.drafts, null, 2) + "\n")
    }

    Process {
        id: t3Finder

        command: ["sh", "-c", "command -v t3"]
        environment: ({
                PATH: root.toolPath
            })
        onExited: code => root.hasT3 = code === 0
    }

    Process {
        id: dirMaker

        command: ["mkdir", "-p", root.cacheDir]
    }

    Process {
        id: statusPoller

        stdout: StdioCollector {
            id: pollOut
        }

        onExited: code => {
            if (code === 0)
                root.applyPoll(pollOut.text);
        }
    }

    Component {
        id: settler

        Process {
            id: settleRun

            onExited: settleRun.destroy()
        }
    }

    Component {
        id: opener

        Process {
            id: openRun

            property string input: ""
            property var job: null

            stdinEnabled: true

            stdout: StdioCollector {
                id: openOut
            }

            stderr: StdioCollector {
                id: openErr
            }

            onStarted: {
                openRun.write(openRun.input);
                openRun.stdinEnabled = false;
            }

            onExited: code => {
                const job = openRun.job;
                const opened = Logic.parseOpened(openOut.text, openErr.text, code);
                if (opened.ok)
                    root.launch(job, opened);
                else
                    root.launchFailed(job.context.key, job.context.label, job.token, {
                        widgetKey: job.context.key,
                        mode: job.mode,
                        feedback: job.feedback
                    }, !!job.create, opened.error);
                openRun.destroy();
            }
        }
    }

    Component {
        id: launcher

        Process {
            id: run

            property string input: ""
            property string widgetKey: ""
            property string widgetLabel: ""
            property string token: ""
            property bool create: false
            property string editId: ""
            property string targetName: ""
            property string targetDetail: ""
            property string shortText: ""
            property var sent: null

            stdinEnabled: true

            stdout: StdioCollector {
                id: out
            }

            stderr: StdioCollector {
                id: err
            }

            onStarted: {
                run.write(run.input);
                run.stdinEnabled = false;
            }

            onExited: code => {
                const res = Logic.parseLaunchResult(out.text, err.text, code);
                if (run.editId)
                    root.runEdits(res.ok ? ["attach", run.editId, res.threadId] : ["discard", run.editId]);
                if (res.ok) {
                    const cur = root.activeJobs[run.widgetKey];
                    const updated = Logic.applyLaunchResult(cur, run.token, Object.assign({
                        editId: run.editId
                    }, res), Date.now());
                    root.replaceDrafts(Logic.dropSentDraft(root.drafts, run.sent));
                    if (updated !== cur)
                        root.setJob(run.widgetKey, updated);
                    Qt.callLater(root.poll);
                } else {
                    root.launchFailed(run.widgetKey, run.widgetLabel, run.token, run.sent, run.create, res.error);
                }
                run.destroy();
            }
        }
    }

    Component {
        id: replySender

        Process {
            id: sendRun

            property string input: ""
            property string widgetKey: ""
            property string widgetLabel: ""
            property string token: ""

            stdinEnabled: true

            stdout: StdioCollector {
                id: sendOut
            }

            stderr: StdioCollector {
                id: sendErr
            }

            onStarted: {
                sendRun.write(sendRun.input);
                sendRun.stdinEnabled = false;
            }

            onExited: code => {
                if (code === 0) {
                    Qt.callLater(root.poll);
                } else {
                    const res = Logic.parseLaunchResult(sendOut.text, sendErr.text, code);
                    const cur = root.activeJobs[sendRun.widgetKey];
                    const updated = Logic.applyLaunchResult(cur, sendRun.token, res, Date.now());
                    if (updated !== cur) {
                        root.replaceDrafts(Logic.returnDraft(root.drafts, updated));
                        root.setJob(sendRun.widgetKey, updated);
                    }
                    Notify.post({
                        summary: `Could not send reply for ${sendRun.widgetLabel}`,
                        body: res.error,
                        urgency: "critical",
                        kind: "widgets"
                    });
                }
                sendRun.destroy();
            }
        }
    }
}
