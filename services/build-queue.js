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

function task(cmd) {
    const words = String(cmd || "").trim().split(/\s+/).filter(w => w !== "");
    while (words.length > 1 && /^[A-Za-z_][A-Za-z0-9_]*=/.test(words[0]))
        words.shift();
    if (words[0] === "env" && words.length > 1) {
        words.shift();
        while (words.length > 1 && /^[A-Za-z_][A-Za-z0-9_]*=/.test(words[0]))
            words.shift();
    }
    if (words.length && (words[0].charAt(0) === "/" || words[0].split("/").length > 2))
        words[0] = words[0].slice(words[0].lastIndexOf("/") + 1);
    return words.join(" ");
}

function ordinal(n) {
    const t = n % 100;
    const s = t >= 11 && t <= 13 ? "th" : ["th", "st", "nd", "rd"][n % 10] || "th";
    return `${n}${s}`;
}

function row(job, now) {
    const building = job.state === "building";
    const progress = Number(job.progress);
    const place = Number(job.place);
    return {
        id: String(job.id),
        building,
        title: title(job),
        thread: "",
        repo: String(job.repo || ""),
        branch: String(job.branch || "").trim(),
        checkout: String(job.checkout || ""),
        slug: String(job.slug || ""),
        queued: Number(job.queued) > 0 ? Number(job.queued) : 0,
        task: task(job.cmd),
        crate: building ? String(job.current || "") : "",
        pr: job.pr && Number(job.pr.number) > 0 ? Number(job.pr.number) : 0,
        box: String((building ? job.where : job.likely_on || job.where) || ""),
        progress: building && isFinite(progress) ? Math.max(0, Math.min(1, progress)) : 0,
        remaining: seconds(job.done_at, now),
        startsIn: building ? 0 : seconds(job.start_at, now),
        place: !building && place > 0 ? place : 0,
        guessed: !!job.guessed
    };
}

function name(r) {
    return r.thread || r.title;
}

function doing(r) {
    const crate = r.crate && r.task.split(/\s+/).indexOf(r.crate) < 0 ? `compiling ${r.crate}` : "";
    return [r.task, crate].filter(s => s !== "").join("  ·  ");
}

function meta(r) {
    const branch = r.branch && r.branch !== name(r) ? r.branch : "";
    const where = r.repo && r.repo !== name(r) ? r.repo : "";
    const place = !r.building && r.place > 0 ? `${ordinal(r.place)} in line` : "";
    return [place, where, r.box, r.pr > 0 ? `#${r.pr}` : "", branch, r.building ? "" : r.task].filter(s => s !== "").join("  ·  ");
}

function left(r) {
    if (!r.building)
        return r.startsIn > 0 ? `in ${duration(r.startsIn)}` : "next";
    if (!(r.remaining >= 0))
        return "building";
    if (r.remaining < 45)
        return "almost done";
    return `${duration(r.remaining)} left`;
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
