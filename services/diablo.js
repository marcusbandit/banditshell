.pragma library

var HEAD = /^>\s*([\s\S]*)$/;
var TRAILING_SLASHES = /\/+$/;
var STATUS_LINE = /^@@status (\d+)$/;

function messageOf(text) {
    const found = HEAD.exec(String(text || "").trim());
    return found ? found[1].trim() : null;
}

function trimSlash(url) {
    return String(url || "").replace(TRAILING_SLASHES, "");
}

function tomlString(text, key) {
    const found = new RegExp(`^\\s*${key}\\s*=\\s*"([^"]*)"`, "m").exec(String(text || ""));
    return found ? found[1].trim() : "";
}

function readConfig(text) {
    return {
        url: trimSlash(tomlString(text, "hub_url")),
        token: tomlString(text, "hub_token"),
        local: /^\s*\[\s*local\s*\]\s*(#.*)?$/m.test(String(text || ""))
    };
}

function faceUrl(url) {
    return url ? `${trimSlash(url)}/app/icon.svg` : "";
}

function moodUrl(url, mood) {
    return url && mood ? `${trimSlash(url)}/app/faces/${mood}.svg` : "";
}

function historyUrl(url, limit) {
    return `${trimSlash(url)}/v1/sections/diablo/messages?limit=${limit}`;
}

function chatRequest(url, text, clientId) {
    return {
        url: `${trimSlash(url)}/v1/chat`,
        body: JSON.stringify({
            text: text,
            source: "desktop",
            stream: true,
            client_id: clientId
        })
    };
}

function parse(text) {
    try {
        return JSON.parse(text);
    } catch (e) {
        return null;
    }
}

function splitStatus(text) {
    const raw = String(text || "");
    const at = raw.lastIndexOf("\n@@status ");
    if (at < 0)
        return {
            status: 0,
            body: raw
        };
    return {
        status: +raw.slice(at + 10).trim() || 0,
        body: raw.slice(0, at)
    };
}

function readLine(line) {
    const out = {
        step: "",
        reply: null,
        error: "",
        status: 0,
        other: "",
        delta: "",
        finished: false
    };
    const raw = String(line || "").trim();
    if (!raw)
        return out;
    const status = STATUS_LINE.exec(raw);
    if (status) {
        out.status = +status[1];
        return out;
    }
    const got = parse(raw);
    if (!got || typeof got !== "object") {
        out.other = raw;
        return out;
    }
    if (got.type === "reply_delta" || got.type === "reply")
        out.delta = String(got.text || "");
    else if (got.type === "tool")
        out.step = String(got.detail || "");
    else if (got.type === "thinking")
        out.step = "thinking";
    else if (got.type === "error")
        out.error = String(got.message || "the local brain failed");
    else if (got.type === "done")
        out.finished = true;
    else if (got.done && typeof got.done === "object")
        out.reply = {
            id: String(got.done.id ?? ""),
            asked: String(got.done.user_id ?? ""),
            text: String(got.done.reply || ""),
            persona: String(got.done.persona || "")
        };
    else if (typeof got.step === "string")
        out.step = got.step;
    else if (got.error)
        out.error = String(got.error.detail || got.error.status || got.error);
    else if (got.detail)
        out.other = String(got.detail);
    return out;
}

function failure(status, leftover) {
    if (status === 401 || status === 403)
        return "Diablo refused this computer's token";
    if (!status)
        return "Diablo's hub did not answer";
    const lines = String(leftover || "").split("\n").map(l => l.trim()).filter(Boolean);
    return lines.length ? lines[lines.length - 1] : `Diablo failed (${status})`;
}

function fallsBack(status, error, local) {
    return !!local && !status && !error;
}

function nameOf(persona) {
    const name = String(persona || "").trim();
    return name ? name.charAt(0).toUpperCase() + name.slice(1) : "Diablo";
}

function metaOf(meta) {
    if (meta && typeof meta === "object")
        return meta;
    return parse(meta) || {};
}

function readHistory(body) {
    const got = parse(body);
    const list = got && Array.isArray(got.messages) ? got.messages : [];
    return list.filter(m => m && (m.role === "user" || m.role === "assistant") && String(m.text || "").trim()).map(m => {
        const meta = metaOf(m.meta);
        return {
            id: String(m.id),
            mine: m.role === "user",
            text: String(m.text).trim(),
            name: m.role === "user" ? "" : nameOf(meta.persona),
            at: +m.ts * 1000 || 0
        };
    });
}

function merge(history, local) {
    const known = Object.create(null);
    history.forEach(m => known[m.id] = true);
    return history.concat(local.filter(m => !m.id || !known[m.id])).sort((a, b) => (a.at || 0) - (b.at || 0));
}

function waitText(seconds, step) {
    const said = step ? step : "thinking";
    return seconds > 0 ? `${said} · ${seconds} s` : said;
}
