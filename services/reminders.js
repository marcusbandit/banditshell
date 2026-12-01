.pragma library

const HORIZON = 12 * 3600;
const GRACE = 60;

function parse(text) {
    let list;
    try {
        list = JSON.parse(text || "");
    } catch (e) {
        return null;
    }
    if (!Array.isArray(list))
        return null;
    const out = [];
    for (const row of list) {
        if (!row || typeof row !== "object")
            continue;
        const due = Date.parse(String(row.next_due_utc ?? "")) / 1000;
        if (!isFinite(due))
            continue;
        out.push({
            key: `${row.id}@${due}`,
            text: String(row.text ?? "").replace(/\s+/g, " ").trim(),
            kind: row.kind === "task" ? "task" : "remind",
            due
        });
    }
    return out;
}

function merge(kept, fresh, now) {
    const seen = Object.create(null);
    const out = [];
    for (const row of fresh) {
        seen[row.key] = true;
        out.push(row);
    }
    for (const row of kept || [])
        if (!seen[row.key] && row.due <= now && now - row.due < GRACE)
            out.push(row);
    return out.sort((a, b) => a.due - b.due);
}

function shown(rows, now) {
    return (rows || []).filter(row => now - row.due < GRACE && row.due - now <= HORIZON);
}

function countdown(left) {
    if (left <= 0)
        return "Due";
    const s = Math.ceil(left);
    const pad = n => String(n).padStart(2, "0");
    if (s < 3600)
        return `${pad(Math.floor(s / 60))}:${pad(s % 60)}`;
    const m = Math.floor(s / 60);
    return `${Math.floor(m / 60)}:${pad(m % 60)}`;
}

function clockOf(due, now) {
    const when = new Date(due * 1000);
    const pad = n => String(n).padStart(2, "0");
    const clock = `${pad(when.getHours())}:${pad(when.getMinutes())}`;
    return due <= now || when.toDateString() === new Date(now * 1000).toDateString() ? clock : `Tomorrow ${clock}`;
}

function nextPoll(failures) {
    if (failures > 0)
        return Math.min(300000, 30000 * Math.pow(2, failures - 1));
    return 30000;
}
