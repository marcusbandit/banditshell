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

function historyUrl(url, limit) {
    return `${trimSlash(url)}/v1/sections/diablo/messages?limit=${limit}`;
}

function shortHost(text) {
    return String(text || "").trim().split(".")[0];
}

function sentFrom(host, detached) {
    const from = {
        source: "desktop",
        client: "launcher",
        window: detached ? "detached" : "attached"
    };
    if (host)
        from.host = host;
    return from;
}

function chatRequest(url, text, clientId, persona, extra, from) {
    const more = extra || {};
    const body = Object.assign({
        text: text,
        stream: true,
        client_id: clientId
    }, from);
    if (persona)
        body.persona = String(persona).toLowerCase();
    if (more.attachments && more.attachments.length)
        body.attachments = more.attachments.slice(0, PER_MESSAGE);
    if (more.replyTo)
        body.reply_to = +more.replyTo;
    if (more.edits)
        body.edits = +more.edits;
    if (more.regenerates)
        body.regenerates = +more.regenerates;
    return {
        url: `${trimSlash(url)}/v1/chat`,
        body: JSON.stringify(body)
    };
}

var PER_MESSAGE = 8;
var FILE_BYTES = 20 * 1024 * 1024;
var NO_WORDS = "What do you make of this?";
var BLOCKS = ["image", "actions", "question", "notice"];
var TYPES = {
    png: "image/png",
    jpg: "image/jpeg",
    jpeg: "image/jpeg",
    webp: "image/webp",
    gif: "image/gif",
    pdf: "application/pdf",
    txt: "text/plain",
    md: "text/markdown",
    json: "application/json",
    csv: "text/csv"
};

function typeOf(name) {
    const dot = String(name || "").lastIndexOf(".");
    const ext = dot >= 0 ? String(name).slice(dot + 1).toLowerCase() : "";
    return TYPES[ext] || "application/octet-stream";
}

function isImage(type) {
    return /^image\/(png|jpe?g|webp|gif)$/.test(String(type || ""));
}

function baseName(path) {
    const parts = String(path || "").replace(/\/+$/, "").split("/");
    return parts[parts.length - 1] || "file";
}

function localPath(url) {
    const raw = String(url || "");
    if (raw.startsWith("file://"))
        return decodeURIComponent(raw.slice(7));
    return raw.startsWith("/") ? raw : "";
}

function uploadUrl(url, name) {
    return `${trimSlash(url)}/v1/files?name=${encodeURIComponent(name)}`;
}

function fileUrl(url, id) {
    return `${trimSlash(url)}/v1/files/${encodeURIComponent(id)}`;
}

function readUpload(text) {
    const got = splitStatus(text);
    if (got.status === 413)
        return { state: "big" };
    if (got.status === 400)
        return { state: "empty" };
    const body = got.status >= 200 && got.status < 300 ? parse(got.body) : null;
    if (!body || typeof body.id !== "string" || !body.id)
        return { state: "failed" };
    return {
        state: "ready",
        id: body.id,
        size: +body.size || 0,
        type: String(body.media_type || "")
    };
}

function hasRoom(tiles) {
    return (tiles || []).length < PER_MESSAGE;
}

function sendable(tiles) {
    return (tiles || []).every(t => t.state === "ready");
}

function eventsUrl(url) {
    return `${trimSlash(url)}/v1/events?ping=10`;
}

function busyUrl(url) {
    return `${trimSlash(url)}/v1/busy`;
}

function stopRequest(url) {
    return {
        url: `${trimSlash(url)}/v1/turns/stop`,
        body: JSON.stringify({ section: "diablo" })
    };
}

function actRequest(url, act) {
    return {
        url: `${trimSlash(url)}/v1/act`,
        body: JSON.stringify(Object.assign({ args: {} }, act, { section: "diablo" }))
    };
}

function answerRequest(url, questionId, choice, from) {
    return {
        url: `${trimSlash(url)}/v1/questions/${encodeURIComponent(questionId)}/answer`,
        body: JSON.stringify(Object.assign({ choices: [choice] }, from))
    };
}

function excerptOf(text) {
    const flat = String(text || "").replace(/\s+/g, " ").trim();
    return flat.length > 160 ? `${flat.slice(0, 159)}…` : flat;
}

function linkTo(message) {
    return {
        id: String(message.id),
        speaker: message.mine ? "You" : speakerOf(message.name),
        excerpt: excerptOf(message.text)
    };
}

function lastMine(messages) {
    const list = messages || [];
    for (let i = list.length - 1; i >= 0; i--)
        if (list[i].mine && list[i].id)
            return list[i];
    return null;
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
        persona: "",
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
    else if (typeof got.persona === "string")
        out.persona = got.persona;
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

function speakerOf(name) {
    return String(name || "").trim().toLowerCase() === "milim" ? "Milim" : "Diablo";
}

function dayKey(at) {
    const d = new Date(at);
    return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
}

function dayLabel(at, now) {
    const day = new Date(at);
    const today = new Date(now);
    today.setHours(0, 0, 0, 0);
    const start = new Date(day);
    start.setHours(0, 0, 0, 0);
    const back = Math.round((today - start) / 86400000);
    if (back <= 0)
        return "Today";
    if (back === 1)
        return "Yesterday";
    const days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
    if (back < 7)
        return days[day.getDay()];
    const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    const same = day.getFullYear() === today.getFullYear();
    return `${day.getDate()} ${months[day.getMonth()]}${same ? "" : ` ${day.getFullYear()}`}`;
}

function turns(messages, now) {
    const out = [];
    let lastDay = "";
    (messages || []).forEach(m => {
        if (!m)
            return;
        const who = m.mine ? "" : speakerOf(m.name);
        const day = m.at ? dayKey(m.at) : lastDay;
        const newDay = !!day && day !== lastDay;
        lastDay = day || lastDay;
        const last = out[out.length - 1];
        if (!newDay && !m.mine && last && !last.mine && last.name === who && !!last.offline === !!m.offline) {
            last.items.push(m);
            return;
        }
        out.push({
            key: m.id || `${m.at}`,
            mine: !!m.mine,
            name: who,
            offline: !!m.offline,
            day: newDay && now ? dayLabel(m.at, now) : "",
            items: [m]
        });
    });
    return out;
}

function atEnd(goal, bottom) {
    return goal >= bottom - 2;
}

var GREETING = "(?:(?:hey|hi|hello|ok|okay|hej|yo|oi)\\W+)?";
var NAMES = {
    Diablo: "\\b(?:dia+blo'?s?|diabolo|dia blo|diavolo)\\b",
    Milim: "\\b(?:m(?:i|ee|e|y)l{1,2}(?:i|y|ee)m{1,2}'?s?|m[ie] lim)\\b"
};

function namedIn(text) {
    const said = String(text || "").replace(/^[\s"'(\[{]+/, "");
    return SPEAKERS.find(who => new RegExp(`^${GREETING}(?:${NAMES[who]})`, "i").test(said)) || "";
}

function withoutName(text) {
    const who = namedIn(text);
    return who ? String(text).replace(new RegExp(`^[\\s"'(\\[{]*${GREETING}(?:${NAMES[who]})\\s*(?:[,.!:;?]+\\s*|$)`, "i"), "") : String(text || "");
}

function recipientOf(text, addressed, offline) {
    if (offline)
        return "Diablo";
    return namedIn(text) || (speakerOf(addressed) === "Milim" ? "Milim" : "");
}

function addressTo(text, name) {
    const rest = withoutName(text);
    const taken = namedIn(rest);
    return name === "Diablo" || name && taken && taken !== name ? `${name}, ${rest}` : rest;
}

function otherSpeaker(name) {
    return speakerOf(name) === "Milim" ? "Diablo" : "Milim";
}

function metaOf(meta) {
    if (meta && typeof meta === "object")
        return meta;
    return parse(meta) || {};
}

function attachmentsOf(meta) {
    return (Array.isArray(meta.attachments) ? meta.attachments : []).filter(a => a && typeof a.id === "string").map(a => ({
                id: a.id,
                name: String(a.name || "file"),
                size: +a.size || 0,
                type: String(a.media_type || typeOf(a.name)),
                path: ""
            }));
}

function replyOf(meta) {
    const r = meta.reply_to;
    if (!r || typeof r !== "object" || r.id === undefined)
        return null;
    return {
        id: String(r.id),
        speaker: r.speaker === "user" || r.speaker === "you" ? "You" : nameOf(r.speaker || "Diablo"),
        excerpt: excerptOf(r.excerpt)
    };
}

function blocksOf(meta) {
    return (Array.isArray(meta.objects) ? meta.objects : []).filter(b => b && BLOCKS.indexOf(b.kind) >= 0);
}

function readHistory(body) {
    const got = parse(body);
    const list = got && Array.isArray(got.messages) ? got.messages : [];
    return list.filter(m => m && (m.role === "user" || m.role === "assistant")).map(m => {
        const meta = metaOf(m.meta);
        const files = m.role === "user" ? attachmentsOf(meta) : [];
        const text = String(m.text || "").trim();
        return {
            id: String(m.id),
            clientId: meta.client_id === undefined || meta.client_id === null ? "" : String(meta.client_id),
            mine: m.role === "user",
            text: files.length && text === NO_WORDS ? "" : text,
            name: m.role === "user" ? "" : nameOf(m.persona || meta.persona),
            to: m.role === "user" && meta.persona ? speakerOf(meta.persona) : "",
            at: +m.ts * 1000 || 0,
            files: files,
            replyTo: replyOf(meta),
            blocks: m.role === "user" ? [] : blocksOf(meta),
            gone: meta.superseded_by !== undefined && meta.superseded_by !== null
        };
    }).filter(m => !m.gone && (m.text || m.files.length || m.blocks.length));
}

function unstored(local, history) {
    return local.filter(m => !history.some(h => m.id && h.id === m.id || m.clientId && h.clientId === m.clientId));
}

function merge(history, local) {
    return history.concat(unstored(local, history)).sort((a, b) => (a.at || 0) - (b.at || 0));
}

function readSnapshot(text) {
    const got = parse(text);
    if (!got || typeof got !== "object" || !String(got.prompt || "").trim())
        return {
            made: 0,
            facts: 0
        };
    return {
        made: +got.made * 1000 || 0,
        facts: +got.facts || 0
    };
}

function freshness(made, now) {
    if (!made)
        return "not synced yet";
    const minutes = Math.max(0, Math.floor((now - made) / 60000));
    if (minutes < 2)
        return "synced just now";
    if (minutes < 60)
        return `synced ${minutes} min ago`;
    const hours = Math.floor(minutes / 60);
    if (hours < 48)
        return `synced ${hours} h ago`;
    return `synced ${Math.floor(hours / 24)} days ago`;
}

function sends(key, modifiers) {
    return (key === 0x01000004 || key === 0x01000005) && !(modifiers & 0x02000000);
}

var TOOLS = {
    "thinking": "",
    "checking mail": "Reading your mail",
    "reading the web": "Reading a page",
    "looking through files": "Browsing files",
    "the lights": "Adjusting the lights",
    "checking reminders": "Checking your reminders",
    "writing the vault": "Writing to the vault"
};
var HOSTS = [["launching on ", "Starting on "], ["T3 on ", "Running T3 on "], ["on ", "Working on "]];

function toolText(words) {
    const flat = String(words || "").replace(/\s+/g, " ").trim();
    if (!flat)
        return "";
    if (Object.prototype.hasOwnProperty.call(TOOLS, flat))
        return TOOLS[flat];
    const host = HOSTS.find(h => flat.startsWith(h[0]));
    const said = host ? host[1] + flat.slice(host[0].length) : /^\S+ing(\s|$)/.test(flat) ? flat : `Checking ${flat}`;
    return said.charAt(0).toUpperCase() + said.slice(1);
}

function readEvent(line) {
    const raw = String(line || "").trim();
    const got = raw.startsWith("data:") ? parse(raw.slice(5)) : null;
    return got && ["busy", "message", "live_words"].indexOf(got.kind) >= 0 ? got : null;
}

function hearWords(known, event, now) {
    const id = String(event.id || "");
    const at = known.findIndex(w => w.id === id);
    if (event.state === "gone" || !event.text)
        return known.filter(w => w.id !== id);
    if (!id || event.section !== "diablo")
        return known;
    const next = known.slice();
    next.splice(at < 0 ? next.length : at, 1, {
        id: id,
        text: String(event.text),
        until: now + (+event.ttl_s || 6) * 1000
    });
    return next;
}

function spokenOf(words, messages) {
    return words.filter(w => !(messages || []).some(m => m.clientId === w.id));
}

function fromOwner(origin) {
    const said = String(origin || "").toLowerCase();
    return said.startsWith("telegram") || said.startsWith("spoken aloud") || /\bapp\b/.test(said);
}

function followTurns(known, event, now) {
    const rows = [];
    (Array.isArray(event.turns) ? event.turns : []).filter(t => t && typeof t === "object").sort((a, b) => (+a.since || 0) - (+b.since || 0)).forEach(t => {
        const key = String(t.id !== undefined ? t.id : `${t.origin}:${t.since}`);
        const words = String(t.words || "thinking");
        const who = t.persona ? speakerOf(t.persona) : "";
        const old = known.find(k => k.key === key);
        const behind = rows.some(r => r.conv === t.conv && r.who === who);
        if (!old)
            rows.push({
                key: key,
                conv: t.conv,
                who: who,
                asked: fromOwner(t.origin),
                words: words,
                since: words === "thinking" ? Math.min(now, +t.since * 1000 || now) : now,
                queued: behind
            });
        else if (old.words !== words || old.queued && !behind)
            rows.push(Object.assign({}, old, {
                words: words,
                since: now,
                queued: false
            }));
        else
            rows.push(old);
    });
    return rows;
}

function readEars(text) {
    const got = parse(text);
    if (!got || typeof got !== "object")
        return null;
    return {
        state: String(got.state || "asleep"),
        dictation: !!got.dictation,
        control: !!got.loop,
        step: String(got.step || ""),
        persona: speakerOf(got.persona),
        at: +got.at * 1000 || 0
    };
}

var SPEAKERS = ["Diablo", "Milim"];
var ENGAGED = ["listening", "thinking", "speaking", "dictating"];

function statusOf(ears, turns, own) {
    const heard = !ears ? "idle" : ears.dictation ? "dictating" : ears.state === "waking" ? "listening" : ears.state;
    const engaged = ENGAGED.indexOf(heard) >= 0;
    const unnamed = ears && !own.waiting ? ears.persona : own.addressed;
    return SPEAKERS.map(who => {
        const talking = engaged && ears.persona === who;
        const mine = turns.filter(t => (t.who || unnamed || who) === who);
        const working = mine.filter(t => !t.queued);
        const turn = working[working.length - 1] || mine[mine.length - 1] || null;
        const waiting = own.waiting && (own.addressed || who) === who;
        const hidden = !!turn && !waiting && (!turn.asked || engaged) && !talking;
        let tool = "";
        let since = 0;
        if (turn) {
            tool = toolText(turn.words);
            since = turn.since;
        } else if (waiting) {
            tool = own.step === "offline" ? "" : toolText(own.step);
            since = own.since;
        } else if (talking && heard === "thinking") {
            tool = toolText(ears.step);
            since = ears.at;
        }
        const busy = !!turn || waiting || talking && heard === "thinking";
        return {
            who: who,
            state: talking ? heard : hidden ? "working in the background" : busy ? tool ? "working" : "thinking" : engaged ? "asleep" : heard,
            busy: busy,
            tool: tool,
            since: since
        };
    });
}

function modesOf(ears, coaching) {
    const on = [];
    if (coaching)
        on.push({
            icon: "school",
            label: "Coach mode"
        });
    if (ears?.control)
        on.push({
            icon: "record_voice_over",
            label: "Speech control"
        });
    if (ears?.dictation)
        on.push({
            icon: "keyboard_voice",
            label: "Dictation"
        });
    return on.length ? on : [
        {
            icon: "forum",
            label: "Normal mode"
        }
    ];
}

function settingUrl(url, key) {
    return `${trimSlash(url)}/v1/settings/${encodeURIComponent(key)}`;
}

function settingOn(body) {
    return ["on", "1", "true", "yes"].indexOf(String(parse(body)?.value ?? "").trim().toLowerCase()) >= 0;
}

function lasted(since, now) {
    const seconds = since ? Math.max(0, Math.floor((now - since) / 1000)) : 0;
    if (seconds < 1)
        return "";
    if (seconds < 60)
        return `${seconds} s`;
    const minutes = Math.floor(seconds / 60);
    return minutes < 60 ? `${minutes} min` : `${Math.floor(minutes / 60)} h ${minutes % 60} min`;
}

var STATE_ICONS = {
    listening: "mic",
    dictating: "mic",
    speaking: "graphic_eq",
    asleep: "bedtime",
    off: "mic_off",
    deaf: "mic_off",
    untrained: "mic_off"
};

function stateIcon(state) {
    return STATE_ICONS[state] || "forum";
}
