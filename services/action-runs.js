.pragma library

const ACTIVE = ["queued", "in_progress", "waiting", "requested", "pending"];
const REPO = /^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/;
const LINGER = 120;
const STALE = 12 * 3600;

function epoch(iso) {
    const t = Date.parse(String(iso || ""));
    return isFinite(t) ? t / 1000 : 0;
}

function repoList(list) {
    const seen = Object.create(null);
    const out = [];
    for (const item of Array.isArray(list) ? list : String(list || "").split(/[\s,]+/)) {
        const name = String(item || "").trim();
        if (REPO.test(name) && !seen[name.toLowerCase()]) {
            seen[name.toLowerCase()] = true;
            out.push(name);
        }
    }
    return out;
}

function median(values) {
    const v = values.filter(x => x > 0).sort((a, b) => a - b);
    if (!v.length)
        return 0;
    const mid = Math.floor(v.length / 2);
    return v.length % 2 ? v[mid] : (v[mid - 1] + v[mid]) / 2;
}

function medians(history) {
    const by = Object.create(null);
    for (const run of Array.isArray(history) ? history : [])
        for (const job of Array.isArray(run) ? run : []) {
            if (!job || job.conclusion !== "success")
                continue;
            const start = epoch(job.started);
            const took = epoch(job.completed) - start;
            if (!start || !(took > 0))
                continue;
            const name = String(job.name || "");
            if (!by[name])
                by[name] = [];
            by[name].push(took);
        }
    const out = {};
    for (const name in by)
        out[name] = median(by[name]);
    return out;
}

function expected(name, table) {
    if (!table)
        return 0;
    if (table[name] > 0)
        return table[name];
    const prefix = `${name} / `;
    let best = 0;
    for (const k in table)
        if (k.indexOf(prefix) === 0)
            best = Math.max(best, table[k]);
    return best;
}

function job(j, want, now) {
    const name = String(j.name || "");
    if (j.status === "completed")
        return { name, state: "done", progress: 1, start: epoch(j.started), finish: epoch(j.completed), expected: want };
    const start = j.status === "in_progress" ? epoch(j.started) : 0;
    if (!start)
        return { name, state: "waiting", progress: 0, start: 0, finish: 0, expected: want };
    const total = Number(j.steps) || 0;
    const floor = total > 0 ? Math.min(1, (Number(j.done) || 0) / total) : 0;
    const time = want > 0 ? Math.max(0, now - start) / want : 0;
    return {
        name,
        state: "running",
        progress: Math.min(0.99, Math.max(floor, time)),
        start,
        finish: want > 0 ? Math.max(now, start + want) : 0,
        expected: want
    };
}

function estimate(jobs, table, startedAt, now) {
    const states = (Array.isArray(jobs) ? jobs : []).map(j => job(j, expected(j.name, table), now));
    const running = states.filter(s => s.state === "running");
    const waiting = states.filter(s => s.state === "waiting");
    let freeAt = now;
    let known = false;
    for (const s of running)
        if (s.finish > 0) {
            freeAt = Math.max(freeAt, s.finish);
            known = true;
        }
    let end = freeAt;
    let last = null;
    for (const s of waiting)
        if (s.expected > 0 && freeAt + s.expected > end) {
            end = freeAt + s.expected;
            last = s;
            known = true;
        }
    let on = null;
    for (const s of running)
        if (!on || s.finish > on.finish || s.finish === on.finish && s.start < on.start)
            on = s;
    if (on)
        return { progress: on.progress, remaining: known ? end - now : -1, job: on.name };
    const span = end - startedAt;
    const waitOn = last ?? waiting[0] ?? null;
    return {
        progress: known && startedAt > 0 && span > 0 ? Math.min(0.99, Math.max(0, (now - startedAt) / span)) : 0,
        remaining: known ? end - now : -1,
        job: waitOn ? waitOn.name : ""
    };
}

function stepName(name) {
    const s = String(name || "").trim();
    const m = /^(Post )?Run ([A-Za-z0-9_.-]+\/[A-Za-z0-9_./-]+)@\S+$/.exec(s);
    return m ? `${m[1] || ""}${m[2]}` : s;
}

function headline(title, workflow) {
    const t = String(title || "").split("\n")[0].trim();
    const m = /^(.*\S)\s+\(#(\d+)\)$/.exec(t);
    const text = m ? m[1] : t;
    return {
        text: text === String(workflow || "") ? "" : text,
        change: m ? Number(m[2]) : 0
    };
}

function lanes(jobs, table, now) {
    const out = [];
    for (const j of Array.isArray(jobs) ? jobs : []) {
        if (!j || j.conclusion === "skipped")
            continue;
        const s = job(j, expected(String(j.name || ""), table), now);
        const total = Number(j.steps) || 0;
        let state = s.state;
        if (state === "done")
            state = j.conclusion === "success" || !j.conclusion ? "done" : j.conclusion === "cancelled" ? "cancelled" : "failed";
        out.push({
            name: s.name,
            state,
            progress: s.progress,
            step: state === "running" ? stepName(j.step) : "",
            at: total > 0 ? Math.min(total, (Number(j.done) || 0) + 1) : 0,
            of: total,
            left: state === "running" && s.finish > 0 ? Math.max(0, s.finish - now) : -1,
            finish: s.finish
        });
    }
    const rank = { done: 0, failed: 0, cancelled: 0, running: 1, waiting: 2 };
    const order = out.map((l, i) => [l, i]).sort((a, b) => {
        const d = rank[a[0].state] - rank[b[0].state];
        if (d)
            return d;
        if (rank[a[0].state] === 0)
            return a[0].finish - b[0].finish || a[1] - b[1];
        if (a[0].state === "running")
            return b[0].progress - a[0].progress || a[1] - b[1];
        return a[1] - b[1];
    }).map(p => p[0]);
    return order.map(l => ({ name: l.name, state: l.state, progress: l.progress, step: l.step, at: l.at, of: l.of, left: l.left }));
}

function busy(list) {
    return (Array.isArray(list) ? list : []).filter(l => l.state === "running").sort((a, b) => (b.left < 0 ? Infinity : b.left) - (a.left < 0 ? Infinity : a.left) || a.progress - b.progress);
}

function key(repo, workflow) {
    return `${String(repo).toLowerCase()}#${workflow}`;
}

function run(r) {
    return {
        id: String(r.id),
        repo: String(r.repo || ""),
        name: String(r.name || r.path || ""),
        workflow: Number(r.workflow) || 0,
        branch: String(r.branch || ""),
        pr: Number(r.pr) > 0 ? Number(r.pr) : 0,
        title: String(r.title || ""),
        status: String(r.status || ""),
        conclusion: String(r.conclusion || ""),
        created: epoch(r.created),
        started: epoch(r.started) || epoch(r.created),
        updated: epoch(r.updated)
    };
}

function parse(text) {
    let data = null;
    try {
        data = JSON.parse(String(text || ""));
    } catch (e) {
        return null;
    }
    if (!data || !Array.isArray(data.repos))
        return null;
    let runs = [];
    for (const list of data.repos)
        if (Array.isArray(list))
            runs = runs.concat(list.filter(r => r && r.id !== undefined).map(run));
    const jobs = data.jobs && typeof data.jobs === "object" ? data.jobs : {};
    return { runs, jobs };
}

function parseHistory(text) {
    let data = null;
    try {
        data = JSON.parse(String(text || ""));
    } catch (e) {
        return null;
    }
    if (!data || !REPO.test(String(data.repo || "")) || !(Number(data.workflow) > 0) || !Array.isArray(data.runs))
        return null;
    return { key: key(data.repo, data.workflow), jobs: medians(data.runs) };
}

function tone(r) {
    if (ACTIVE.indexOf(r.status) >= 0)
        return r.status === "in_progress" ? "running" : "queued";
    if (r.conclusion === "success")
        return "success";
    if (r.conclusion === "cancelled" || r.conclusion === "skipped")
        return "cancelled";
    return "failure";
}

function shown(r, seen, now, linger) {
    return ACTIVE.indexOf(r.status) >= 0 || r.status === "completed" && !!seen && seen[r.id] > 0 && now - r.updated < (linger ?? LINGER);
}

function remember(seen, snapshot, now) {
    const out = {};
    for (const id in seen || {})
        if (now - seen[id] < 3600)
            out[id] = seen[id];
    for (const r of snapshot ? snapshot.runs : [])
        if (ACTIVE.indexOf(r.status) >= 0)
            out[r.id] = now;
    return out;
}

function latest(runs) {
    const newest = Object.create(null);
    const running = Object.create(null);
    for (const r of runs) {
        const k = key(r.repo, r.workflow || r.name);
        if (ACTIVE.indexOf(r.status) >= 0)
            running[k] = Math.max(running[k] || 0, r.started);
        else if (!newest[k] || r.started > newest[k].started || r.started === newest[k].started && r.id > newest[k].id)
            newest[k] = r;
    }
    return runs.filter(r => {
        if (ACTIVE.indexOf(r.status) >= 0)
            return true;
        const k = key(r.repo, r.workflow || r.name);
        return newest[k] === r && !(running[k] > r.started);
    });
}

function rows(snapshot, tables, seen, now, linger) {
    if (!snapshot)
        return [];
    const picked = latest(snapshot.runs.filter(r => shown(r, seen, now, linger))).sort((a, b) => a.started - b.started || (a.id < b.id ? -1 : 1));
    return picked.map(r => {
        const state = tone(r);
        const table = tables && tables[key(r.repo, r.workflow)] ? tables[key(r.repo, r.workflow)].jobs : null;
        const guess = state === "running" ? estimate(snapshot.jobs[r.id], table, r.started, now) : null;
        const head = headline(r.title, r.name);
        const shownLanes = state === "running" ? lanes(snapshot.jobs[r.id], table, now) : [];
        return {
            id: r.id,
            repo: r.repo.split("/").pop(),
            workflow: r.name,
            where: r.pr > 0 ? `#${r.pr}` : r.branch,
            state,
            progress: guess ? guess.progress : state === "queued" ? 0 : 1,
            remaining: guess ? guess.remaining : -1,
            job: guess ? guess.job : "",
            title: head.text,
            change: head.change > 0 && head.change !== r.pr ? `#${head.change}` : "",
            lanes: JSON.stringify(shownLanes),
            lines: JSON.stringify(busy(shownLanes))
        };
    });
}

function wanted(snapshot, tables, tried, now) {
    const out = [];
    const seen = Object.create(null);
    for (const r of snapshot ? snapshot.runs : []) {
        if (r.status !== "in_progress" || !(r.workflow > 0) || !REPO.test(r.repo))
            continue;
        const k = key(r.repo, r.workflow);
        const have = tables && tables[k];
        if (seen[k] || have && now - have.at < STALE || tried && now - (tried[k] || 0) < 600)
            continue;
        seen[k] = true;
        out.push({ key: k, repo: r.repo, workflow: r.workflow });
    }
    return out;
}

function left(r) {
    if (r.state === "queued")
        return "queued";
    if (r.state === "success")
        return "done";
    if (r.state === "failure")
        return "failed";
    if (r.state === "cancelled")
        return "cancelled";
    if (!(r.remaining >= 0))
        return "running";
    if (r.remaining < 45)
        return "almost done";
    const m = Math.max(1, Math.round(r.remaining / 60));
    if (m < 60)
        return `${m} min left`;
    const h = Math.floor(m / 60);
    return m % 60 ? `${h} h ${m % 60} min left` : `${h} h left`;
}

function soon(lane) {
    if (lane.left >= 0) {
        const m = Math.max(1, Math.round(lane.left / 60));
        if (m < 60)
            return `${m} min`;
        return m % 60 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${m / 60} h`;
    }
    return lane.of > 0 ? `${lane.at}/${lane.of}` : "";
}

function counts(list) {
    let active = 0;
    for (const r of list)
        if (r.state === "running" || r.state === "queued")
            active++;
    return { active, finished: list.length - active };
}

function nextPoll(shownRows, failures, activeRows) {
    if (failures > 0)
        return Math.min(600000, 60000 * Math.pow(2, failures - 1));
    if (activeRows > 0)
        return 30000;
    return shownRows > 0 ? 60000 : 180000;
}

function edits(oldIds, newIds) {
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
