.pragma library

const SHOWN = ["building", "waiting"];

function endpoint(configured, ipv4, port) {
    const set = String(configured || "").trim();
    if (set) {
        const full = /^https?:\/\//.test(set) ? set : `http://${set}`;
        return /^https?:\/\/[^/]+\/?$/.test(full) ? `${full.replace(/\/$/, "")}/status` : full;
    }
    const ip = String(ipv4 || "").trim().split(/\s+/)[0] || "";
    if (!/^\d{1,3}(\.\d{1,3}){3}$/.test(ip))
        return "";
    return `http://${ip}:${port}/status`;
}

function seconds(at, now) {
    const n = Number(at);
    return isFinite(n) && n > 0 ? Math.max(0, n - now) : -1;
}

function title(job) {
    const branch = String(job.branch || "").trim();
    if (branch)
        return branch;
    const slug = String(job.slug || "").trim();
    if (slug)
        return slug;
    return String(job.cmd || "").trim().split(/\s+/).slice(0, 3).join(" ");
}

function row(job, now) {
    const building = job.state === "building";
    const progress = Number(job.progress);
    const queued = Number(job.queued) > 0 ? Number(job.queued) : 0;
    const started = Number(job.started) > 0 ? Number(job.started) : Number(job.start_at);
    const since = building ? started : queued;
    return {
        id: String(job.id),
        building,
        title: title(job),
        thread: "",
        project: "",
        icon: "",
        glyph: "",
        tint: "",
        repo: String(job.repo || ""),
        checkout: String(job.checkout || ""),
        slug: String(job.slug || ""),
        threadId: String(job.thread || ""),
        queued,
        progress: building && isFinite(progress) ? Math.max(0, Math.min(1, progress)) : 0,
        elapsed: since > 0 ? Math.max(0, now - since) : -1,
        remaining: seconds(job.done_at, now),
        guessed: !!job.guessed
    };
}

function name(r) {
    return r.thread || r.title;
}

function project(r) {
    return r.project || r.repo || r.slug || "";
}

function label(r) {
    return project(r) || name(r);
}

function meta(r) {
    const since = duration(r.elapsed);
    return [project(r) !== name(r) ? project(r) : "", since ? `${r.building ? "running" : "waiting"} ${since}` : ""].filter(s => s !== "").join("  ·  ");
}

function left(r) {
    if (!(r.remaining >= 0))
        return r.building ? "building" : "waiting";
    if (r.building && r.remaining < 45)
        return "almost done";
    return r.building ? `${duration(r.remaining)} left` : `done in ${duration(r.remaining)}`;
}

function initial(r) {
    const first = Array.from(String(project(r) || name(r)).replace(/^[^A-Za-z0-9\u00C0-\uFFFF]+/, ""))[0] || "";
    return first.toUpperCase();
}

function fileUrl(path) {
    const p = String(path || "");
    return p.charAt(0) === "/" ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "";
}

function drained(s) {
    return s > 0 ? `Queue empty in ${duration(s)}` : "";
}

function parse(text) {
    let data = null;
    try {
        data = JSON.parse(String(text || ""));
    } catch (e) {
        return null;
    }
    if (!data || !Array.isArray(data.jobs))
        return null;
    const now = Number(data.now) > 0 ? Number(data.now) : Date.now() / 1000;
    const jobs = data.jobs.filter(j => j && j.id !== undefined && SHOWN.indexOf(j.state) >= 0);
    const building = jobs.filter(j => j.state === "building").map(j => row(j, now));
    const waiting = jobs.filter(j => j.state === "waiting").sort((a, b) => (a.place || 0) - (b.place || 0)).map(j => row(j, now));
    return {
        host: String(data.host || ""),
        rows: building.concat(waiting),
        building: building.length,
        waiting: waiting.length,
        emptyIn: building.length + waiting.length ? seconds(data.drained, now) : 0
    };
}

function duration(s) {
    if (!(s >= 0))
        return "";
    const r = Math.max(1, Math.round(s));
    if (r < 60)
        return `${r}s`;
    const m = Math.round(r / 60);
    if (m < 60)
        return `${m}m`;
    const h = Math.floor(m / 60);
    return m % 60 ? `${h}h ${m % 60}m` : `${h}h`;
}

function steps(oldIds, newIds) {
    const out = [];
    const list = oldIds.slice();
    const keep = Object.create(null);
    for (const id of newIds)
        keep[id] = true;
    for (let i = list.length - 1; i >= 0; i--)
        if (!keep[list[i]]) {
            out.push({ op: "remove", at: i });
            list.splice(i, 1);
        }
    for (let i = 0; i < newIds.length; i++) {
        const id = newIds[i];
        if (list[i] === id)
            continue;
        const from = list.indexOf(id, i);
        if (from < 0) {
            out.push({ op: "insert", at: i, id });
            list.splice(i, 0, id);
        } else {
            out.push({ op: "move", from, to: i });
            list.splice(from, 1);
            list.splice(i, 0, id);
        }
    }
    return out;
}

function nextPoll(rows, failures) {
    if (failures > 0)
        return Math.min(120000, 15000 * Math.pow(2, failures - 1));
    return rows > 0 ? 2000 : 15000;
}
