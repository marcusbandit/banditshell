.pragma library

const GRACE = 5 * 60;

function tomlString(text, key) {
    const found = new RegExp(`^\\s*${key}\\s*=\\s*(?:"([^"]*)"|'([^']*)')`, "m").exec(String(text || "").split(/^\s*\[/m)[0]);
    return found ? found[1] ?? found[2] : "";
}

function envUrl(text) {
    for (const line of String(text || "").split("\n")) {
        const at = line.indexOf("=");
        if (at > 0 && line.slice(0, at).trim() === "DIABLO_HUB_URL") {
            const value = line.slice(at + 1).trim().replace(/^"+|"+$/g, "");
            if (value)
                return value;
        }
    }
    return "";
}

function endpoint(config, env) {
    const url = (envUrl(env) || tomlString(config, "hub_url")).replace(/\/+$/, "");
    const token = tomlString(config, "hub_token");
    return /^https?:\/\//.test(url) && token ? { url: `${url}/v1/reminders`, token } : null;
}

function parse(text) {
    let list;
    try {
        list = JSON.parse(text || "")?.reminders;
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
    return (rows || []).filter(row => row.due <= now && now - row.due < GRACE);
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
