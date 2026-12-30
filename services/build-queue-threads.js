.pragma library

const NESTED = "/.claude/worktrees/";
const AGENT = /\/\.claude\/worktrees\/agent-([A-Za-z0-9]+)$/;
const SCRATCH = "/.t3/scratch";
const SLACK = 120;

function clean(path) {
    const p = String(path || "").trim().replace(/\/+$/, "");
    return p.charAt(0) === "/" ? p.replace(/\/{2,}/g, "/") : "";
}

function ancestors(path) {
    const out = [];
    let p = clean(path);
    while (p) {
        out.push(p);
        p = p.slice(0, p.lastIndexOf("/"));
    }
    return out;
}

function agentOf(path) {
    const m = AGENT.exec(path);
    return m ? m[1] : "";
}

function levels(checkout, slug) {
    const ups = ancestors(checkout);
    const name = String(slug || "").trim();
    const top = name ? ups.findIndex(p => p.slice(p.lastIndexOf("/") + 1) === name) : -1;
    const out = ups.slice(0, Math.max(0, top) + 1);
    const last = out[out.length - 1] || "";
    const cut = last.indexOf(NESTED);
    if (cut > 0)
        out.push(last.slice(0, cut));
    return out;
}

function lookups(jobs) {
    const paths = [];
    const agents = [];
    const threads = [];
    const seen = Object.create(null);
    let first = 0;
    for (const j of jobs || []) {
        const q = Number(j.queued);
        if (q > 0 && (!first || q < first))
            first = q;
        const id = String(j.threadId || "");
        if (id && !seen["t" + id]) {
            seen["t" + id] = true;
            threads.push(id);
        }
        for (const p of levels(j.checkout, j.slug)) {
            if (!seen["p" + p]) {
                seen["p" + p] = true;
                paths.push(p);
            }
            const a = agentOf(p);
            if (a && !seen["a" + a]) {
                seen["a" + a] = true;
                agents.push(a);
            }
        }
    }
    return { paths, agents, threads, since: first ? new Date((first - SLACK) * 1000).toISOString() : "" };
}

function key(jobs) {
    const l = lookups(jobs);
    const ids = (jobs || []).map(j => String(j.id ?? "")).sort();
    return l.paths.length ? l.paths.concat(l.agents, ids).join("\n") : "";
}

function stamp(at) {
    const t = Date.parse(String(at || ""));
    return isFinite(t) ? t / 1000 : 0;
}

const HUES = {
    red: "red",
    rose: "red",
    orange: "yellow",
    amber: "yellow",
    yellow: "yellow",
    lime: "green",
    green: "green",
    emerald: "green",
    teal: "cyan",
    cyan: "cyan",
    sky: "cyan",
    blue: "blue",
    indigo: "blue",
    violet: "magenta",
    purple: "magenta",
    fuchsia: "magenta",
    pink: "magenta"
};

function hue(name) {
    return HUES[String(name || "").toLowerCase()] || "";
}

function project(p) {
    const shown = p.icon && typeof p.icon === "object" ? p.icon : {};
    const favicon = clean(p.favicon);
    return {
        id: String(p.id || ""),
        title: String(p.title || "").trim(),
        root: clean(p.root),
        icon: favicon,
        glyph: shown.kind === "emoji" ? String(shown.emoji || "") : "",
        tint: shown.kind === "lucide" ? hue(shown.color) : ""
    };
}

function parse(text) {
    let data = null;
    try {
        data = JSON.parse(String(text || ""));
    } catch (e) {
        return null;
    }
    if (!data || !Array.isArray(data.threads) || !Array.isArray(data.agents))
        return null;
    return {
        host: String(data.host || ""),
        threads: data.threads.filter(t => t && String(t.title || "").trim()).map(t => ({
                    id: String(t.id || ""),
                    title: String(t.title).trim(),
                    worktree: clean(t.worktree),
                    root: clean(t.root),
                    updated: stamp(t.updated),
                    running: !!t.running,
                    child: !!t.child,
                    project: String(t.project || "")
                })),
        agents: data.agents.filter(a => a && a.native).map(a => ({
                    native: String(a.native),
                    title: String(a.title || "").trim() || String(a.parent || "").trim(),
                    project: String(a.project || "")
                })),
        projects: (Array.isArray(data.projects) ? data.projects : []).filter(p => p && p.id).map(project),
        folders: (Array.isArray(data.folders) ? data.folders : []).filter(f => f && f.path).map(f => ({
                    path: clean(f.path),
                    home: clean(f.home),
                    icon: clean(f.icon)
                }))
    };
}

function best(list, queued, strict) {
    const ok = strict ? list.filter(t => t.running || t.updated >= queued - SLACK) : list;
    ok.sort((a, b) => (b.running - a.running) || (b.updated - a.updated));
    return ok.length ? ok[0] : null;
}

function threadFor(found, job) {
    if (!found || !job)
        return null;
    const named = job.threadId ? found.threads.find(t => t.id === job.threadId) : null;
    if (named)
        return named;
    const at = Number(job.queued) > 0 ? Number(job.queued) : 0;
    for (const p of levels(job.checkout, job.slug)) {
        const a = agentOf(p);
        const hit = a ? found.agents.find(x => x.native === a && x.title) : null;
        if (hit)
            return hit;
        const own = found.threads.filter(t => t.worktree === p);
        if (own.length)
            return best(own, at, false);
        const shared = found.threads.filter(t => !t.worktree && !t.child && t.root === p);
        if (shared.length)
            return best(shared, at, true);
    }
    return null;
}

function pick(found, job) {
    const t = threadFor(found, job);
    return t ? t.title : "";
}

function projectFor(found, job, thread) {
    if (!found || !job)
        return null;
    const own = thread && thread.project ? found.projects.find(p => p.id === thread.project) : null;
    if (own && !own.root.endsWith(SCRATCH))
        return own;
    const ups = levels(job.checkout, job.slug);
    for (const p of ups) {
        const folder = found.folders.find(f => f.path === p);
        const hit = found.projects.find(x => x.root === p || (folder && folder.home && x.root === folder.home));
        if (hit)
            return hit;
    }
    return namesake(found.projects, base(ups[ups.length - 1]));
}

function base(path) {
    return String(path || "").replace(/^.*\//, "");
}

function namesake(projects, folder) {
    const fits = projects.filter(p => base(p.root) && folder.startsWith(base(p.root) + "-"));
    fits.sort((a, b) => base(b.root).length - base(a.root).length);
    return fits[0] || null;
}

function folderIcon(found, job) {
    if (!found || !job)
        return "";
    for (const p of levels(job.checkout, job.slug)) {
        const hit = found.folders.find(f => f.path === p && f.icon);
        if (hit)
            return hit.icon;
    }
    return "";
}

function describe(found, job) {
    const thread = threadFor(found, job);
    const p = projectFor(found, job, thread);
    return {
        thread: thread ? thread.title : "",
        project: p ? p.title : "",
        icon: (p ? p.icon : "") || (p && p.glyph ? "" : folderIcon(found, job)),
        glyph: p ? p.glyph : "",
        tint: p ? p.tint : ""
    };
}

function sameHost(found, host) {
    return !!found && !!found.host && found.host === String(host || "");
}
