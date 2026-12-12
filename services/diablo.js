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

function roomLeft(tiles) {
    return Math.max(0, PER_MESSAGE - (tiles || []).length);
}

function sendable(tiles) {
    return (tiles || []).length <= PER_MESSAGE && tiles.every(t => t.state === "ready");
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
            acted: String(got.done.expressive || ""),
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
        out.push({
            key: m.id || `${m.at}`,
            mine: !!m.mine,
            name: who,
            offline: !!m.offline,
            day: newDay && now ? dayLabel(m.at, now) : "",
            newDay: newDay,
            message: m
        });
    });
    return out.map(t => Object.assign(t, {
            stamp: JSON.stringify([t.day, Object.assign({}, t.message, { spokenBy: null })])
        }));
}

function joined(list, index) {
    const above = list[index - 1];
    const here = list[index];
    return !!above && !!here && !here.newDay && !here.mine && !above.mine && above.name === here.name && above.offline === here.offline;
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
    return who ? String(text).replace(new RegExp(`^\\s*${GREETING}(?:${NAMES[who]})\\s*(?:[,!?;]+\\s*|[,.!:;?]+(?:\\s+|$)|$)`, "i"), "") : String(text || "");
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
            acted: m.role === "user" ? "" : String(m.expressive || "").trim(),
            spokenBy: m.aloud === "none" ? null : spokenBy(m.voice),
            name: m.role === "user" ? "" : nameOf(m.persona || meta.persona),
            to: m.role === "user" && meta.persona ? speakerOf(meta.persona) : "",
            at: +m.ts * 1000 || 0,
            files: files,
            origin: originOf(m, meta),
            replyTo: replyOf(meta),
            blocks: m.role === "user" ? [] : blocksOf(meta),
            gone: meta.superseded_by !== undefined && meta.superseded_by !== null
        };
    }).filter(m => !m.gone && (m.text || m.files.length || m.blocks.length));
}

var ENGINES = {
    fish: "Fish",
    cartesia: "Cartesia",
    openai: "OpenAI",
    kokoro: "Kokoro",
    piper: "Piper"
};
var CUE = /<\/?(?:whisper|emphasis|soft|fast|slow|stress|forceful)>|\[[^\[\]\n]{2,30}\](?!\()/gi;
var LEADS = /^(\u0001[^\u0002]*\u0002)[ \t]+(?=#{1,6} |```|~~~|[-*+] |\d+[.)] |[|>])/gm;

function spokenBy(voice) {
    if (!voice || !voice.engine)
        return null;
    const name = ENGINES[voice.engine] || String(voice.engine);
    const named = voice.model && (voice.engine === "fish" || voice.engine === "cartesia");
    return {
        name: named ? `${name} ${voice.model}` : name,
        cues: !!voice.cues
    };
}

function wordsOf(message, acted) {
    return acted && message.acted || message.text || "";
}

function drawnWords(message, acted) {
    if (!acted || !message.acted)
        return message.text || "";
    const known = cuesOf(message, acted);
    const marked = message.acted.replace(CUE, cue => known.includes(cue) ? `\u0001${cue}\u0002` : cue).replace(/\u0002\u0001/g, "").replace(LEADS, "$1\n\n");
    return marked.replace(/\u0001([^\u0002]*)\u0002/g, (whole, cue, at) => {
        const touches = marked[at - 1] === "`" || marked[at + whole.length] === "`";
        return touches ? cue : `\`${cue}\``;
    });
}

function cuesOf(message, acted) {
    if (!acted || !message.acted)
        return [];
    return (message.acted.match(CUE) || []).filter(cue => !(message.text || "").includes(cue));
}

function voiceParts(message, acted) {
    if (!acted || !message.spokenBy)
        return [];
    const dropped = message.acted && message.acted !== message.text && !message.spokenBy.cues;
    return [message.spokenBy.name].concat(dropped ? ["Cues not spoken"] : []);
}

function unstored(local, history) {
    return local.filter(m => !history.some(h => m.id && h.id === m.id || m.clientId && h.clientId === m.clientId));
}

function withReply(local, clientId, asked, reply) {
    return local.map(m => m.mine && m.clientId === clientId && !m.id ? Object.assign({}, m, {
            id: asked
        }) : m).concat([reply]);
}

function readPlaces(body) {
    const out = {};
    (parse(body)?.messages || []).forEach(m => {
        const at = m && m.role === "assistant" ? metaOf(m.meta).voice_place : null;
        if (at && at.text)
            out[String(m.id)] = String(at.text);
    });
    return out;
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
    return got && ["busy", "message", "voiced", "live_words", "voice_place"].indexOf(got.kind) >= 0 ? got : null;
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
    const unnamed = own.pending.length ? own.pending[0].who : ears ? ears.persona : own.addressed;
    return SPEAKERS.map(who => {
        const talking = engaged && ears.persona === who;
        const mine = turns.filter(t => (t.who || unnamed || who) === who);
        const working = mine.filter(t => !t.queued);
        const turn = working[working.length - 1] || mine[mine.length - 1] || null;
        const sent = own.pending.filter(t => (t.who || who) === who).pop();
        const waiting = !!sent;
        const hidden = !!turn && !waiting && (!turn.asked || engaged) && !talking;
        let tool = "";
        let since = 0;
        if (turn) {
            tool = toolText(turn.words);
            since = turn.since;
        } else if (waiting) {
            tool = sent.step === "offline" ? "" : toolText(sent.step);
            since = sent.since;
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

var SOURCES = {
    voice: ["mic", "Spoken"],
    desktop: ["keyboard", "Written"],
    telegram: ["send", "Telegram"],
    phone: ["smartphone", "Phone"],
    fleet: ["smartphone", "App"],
    web: ["language", "Web"],
    hub: ["notifications", "Unprompted"]
};
var ALOUD = {
    all: ["record_voice_over", "Spoken"],
    part: ["record_voice_over", "Partly spoken"],
    short: ["record_voice_over", "Summary spoken"],
    cut: ["record_voice_over", "Cut off"],
    none: ["voice_over_off", "Not spoken"]
};
var UNTOLD = ["forum", "Voice"];
var KINDS = {
    phone: "smartphone",
    laptop: "laptop",
    tablet: "tablet",
    server: "dns"
};

function originOf(message, meta) {
    const source = String(message.source || message.channel || "");
    const mine = message.role === "user";
    const told = mine ? null : ALOUD[message.aloud] || null;
    const talk = !mine && source === "voice";
    const known = talk ? told || UNTOLD : SOURCES[source] || (source ? ["forum", source] : null);
    const from = mine && meta.origin && typeof meta.origin === "object" ? meta.origin : null;
    if (from) {
        const rows = (Array.isArray(from.rows) ? from.rows : []).concat(Array.isArray(from.attached) ? from.attached : []).filter(r => r && r.label && r.value).map(r => ({
                    label: String(r.label),
                    value: String(r.value)
                }));
        const value = label => rows.find(r => r.label === label)?.value ?? "";
        const spoken = from.input === "voice" || from.input === "voice note";
        const client = value("Client");
        const parts = [from.input === "voice" ? "Spoken" : value("Input"), from.client === "ears" ? "" : client, value("Window"), value("Device") || String(from.device || "")];
        return {
            icon: spoken ? "mic" : KINDS[from.kind] || "keyboard",
            parts: parts.filter((p, i) => p && parts.indexOf(p) === i),
            rows: rows
        };
    }
    if (!known)
        return null;
    const steps = mine ? [] : (Array.isArray(meta.steps) ? meta.steps : []).map(t => String(t?.tool || t?.step || "")).filter(Boolean);
    return {
        icon: known[0],
        parts: told && !talk ? [known[1], told[1]] : [known[1]],
        rows: steps.length ? [
            {
                label: "Tools",
                value: steps.filter((t, i) => steps.indexOf(t) === i).join(", ")
            }
        ] : []
    };
}

function readVoice(text) {
    const cards = parse(text)?.cards;
    if (!Array.isArray(cards))
        return null;
    const card = cards.filter(c => c && c.voiced && c.kind === "reply" && Array.isArray(c.said) && c.said.length).pop();
    if (!card)
        return null;
    return {
        id: String(card.id || ""),
        message: String(card.message || ""),
        who: nameOf(card.persona),
        text: (card.lines || []).join(" "),
        lines: card.said.map(l => ({
                    text: String(l.text || ""),
                    at: +l.at || 0,
                    words: Array.isArray(l.words) ? l.words : []
                })),
        until: +card.until || 0,
        speaking: card.spoken === "speaking"
    };
}

function readDelay(text) {
    return (+parse(text)?.delay_ms || 0) / 1000;
}

function voiceEnds(voice) {
    const last = voice?.lines[voice.lines.length - 1];
    if (!last)
        return 0;
    return last.at + (last.words.length ? last.words[last.words.length - 1][1] : 0);
}

function saying(voice, now) {
    return !!voice && voice.speaking && now < voiceEnds(voice) + 20;
}

function wordKey(word) {
    return String(word).toLowerCase().replace(/[^0-9a-z\u00c0-\u1fff\u2c00-\u2dff\u3040-\ufeff]/g, "");
}

function wordsIn(text) {
    const out = [];
    const finder = /\S+/g;
    let hit = finder.exec(text);
    while (hit) {
        const key = wordKey(hit[0]);
        if (key)
            out.push({
                key: key,
                start: hit.index,
                end: hit.index + hit[0].length
            });
        hit = finder.exec(text);
    }
    return out;
}

var AHEAD = 60;

function without(plain, cues) {
    return (cues || []).reduce((text, cue) => {
        const exact = cue.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/^</, "<[^A-Za-z/]?");
        return text.replace(new RegExp(exact, "g"), found => " ".repeat(found.length));
    }, String(plain));
}

function placeWords(plain, lines, cues) {
    const shown = wordsIn(without(plain, cues));
    let at = 0;
    return (lines || []).map(line => {
        const from = at;
        const keys = line.text.split(/\s+/).filter(Boolean).map(wordKey);
        const spots = keys.map(key => {
            for (let i = at; key && i < Math.min(shown.length, at + AHEAD); i++) {
                if (shown[i].key !== key)
                    continue;
                at = i + 1;
                return {
                    start: shown[i].start,
                    end: shown[i].end
                };
            }
            return null;
        });
        const spoken = keys.filter(Boolean).length;
        if (spoken < 3 || spots.filter(Boolean).length >= spoken * 0.7)
            return spots;
        at = from;
        return keys.map(() => null);
    });
}

function placeOf(plain, heard, cues) {
    const shown = wordsIn(without(plain, cues));
    const tail = wordsIn(heard).map(w => w.key);
    let best = 0;
    let found = null;
    shown.forEach((word, i) => {
        let same = 0;
        while (same < tail.length && same <= i && shown[i - same].key === tail[tail.length - 1 - same])
            same += 1;
        if (same > best) {
            best = same;
            found = {
                start: word.start,
                end: word.end
            };
        }
    });
    return best >= Math.min(2, tail.length) ? found : null;
}

function saidAll(plain, place, cues) {
    return wordsIn(without(plain, cues).slice(place.end)).length < 2;
}

function wordNow(lines, clock, until) {
    if (until > 0 && clock >= until)
        return null;
    let line = -1;
    (lines || []).forEach((l, i) => {
        if (l.at <= clock)
            line = i;
    });
    if (line < 0)
        return null;
    const words = lines[line].words;
    let word = -1;
    words.forEach((w, i) => {
        if (clock - lines[line].at >= w[0])
            word = i;
    });
    if (word < 0 || word === words.length - 1 && clock - lines[line].at > words[word][1])
        return null;
    return {
        line: line,
        word: word
    };
}

function voiceMessage(voice, messages) {
    if (!voice)
        return "";
    if (voice.message)
        return voice.message;
    const said = voice.lines.map(l => wordsIn(l.text).map(w => w.key)).reduce((a, b) => a.concat(b), []);
    if (!said.length)
        return "";
    const near = (messages || []).filter(m => m.id && !m.mine && m.name === voice.who).slice(-6).reverse();
    const found = near.find(m => {
        const has = Object.create(null);
        wordsIn(m.text).forEach(w => has[w.key] = true);
        return said.filter(w => has[w]).length >= said.length * 0.8;
    });
    return found ? found.id : "";
}

var EARS = "http://127.0.0.1:8758/v1/ears";

function readRequest(message) {
    return {
        url: `${EARS}/read`,
        body: JSON.stringify({
            text: message.text,
            persona: speakerOf(message.name).toLowerCase(),
            message: message.id
        })
    };
}

function stopReadRequest() {
    return {
        url: `${EARS}/read/stop`,
        body: "{}"
    };
}

function readFailure(text) {
    const got = splitStatus(text);
    if (got.status === 200)
        return "";
    if (!got.status)
        return "Voice is offline";
    const why = String(parse(got.body)?.why || "");
    return why ? why.charAt(0).toUpperCase() + why.slice(1).replace(/ \(.*\)$/, "") : "Read aloud failed";
}

function handoff(from) {
    const files = from.tiles.concat(from.later || []).map(f => ({
                path: f.path || from.stored?.[f.id] || "",
                name: f.name,
                id: f.id || ""
            })).filter(f => f.path || f.id);
    return JSON.stringify({
        draft: from.draft,
        addressed: from.addressed,
        files: files.map(f => f.path),
        names: files.map(f => f.name),
        ids: files.map(f => f.path ? "" : f.id),
        replyTo: from.replyTo,
        editing: from.editing
    });
}

function afterDraft(draft, typed) {
    return typed && draft.trim() ? `${draft.replace(/\s+$/, "")}\n${typed}` : typed || draft;
}

function readHandoff(text) {
    const got = parse(text) || {};
    const names = Array.isArray(got.names) ? got.names : [];
    const ids = Array.isArray(got.ids) ? got.ids : [];
    return {
        draft: String(got.draft || ""),
        addressed: String(got.addressed || ""),
        files: (Array.isArray(got.files) ? got.files : []).map((path, i) => ({
                    path: String(path),
                    name: String(names[i] || ""),
                    id: String(ids[i] || "")
                })),
        replyTo: got.replyTo || null,
        editing: got.editing || null
    };
}

function usageUrl(url, days) {
    return `${trimSlash(url)}/v1/usage?days=${days}`;
}

function money(value) {
    if (value > 0 && value < 0.01)
        return "< $0.01";
    return `$${value.toFixed(value >= 100 ? 0 : 2)}`;
}

function amount(value) {
    if (value >= 1e9)
        return `${(value / 1e9).toFixed(1)}B`;
    if (value >= 1e6)
        return `${(value / 1e6).toFixed(value >= 1e8 ? 0 : 1)}M`;
    if (value >= 1e4)
        return `${Math.round(value / 1e3)}k`;
    if (value >= 1e3)
        return `${(value / 1e3).toFixed(1)}k`;
    return String(Math.round(value));
}

function counted(value, unit) {
    if (unit === "usd")
        return money(value);
    if (unit === "percent")
        return `${Math.round(value)}%`;
    if (unit === "bytes")
        return value >= 1e6 ? `${(value / 1e6).toFixed(1)} MB` : value >= 1e3 ? `${(value / 1e3).toFixed(value >= 1e4 ? 0 : 1)} kB` : `${Math.round(value)} B`;
    if (unit === "seconds")
        return value >= 90 ? `${Math.round(value / 60)} min` : `${Math.round(value)} s`;
    return `${amount(value)} ${unit}`;
}

var THEIR_SPAN = {
    1: "today",
    7: "week",
    30: "month",
    90: "month"
};

function costOver(service, days) {
    if (service.cost_kind === "credits" || service.cost_kind === "api value")
        return null;
    const span = service.window || service.month;
    const ours = typeof span?.cost === "number" ? span.cost : null;
    const theirs = service.cost_kind === "provider" ? service.provider?.[THEIR_SPAN[days]] : null;
    if (typeof theirs !== "number" || ours !== null && span.unpriced === 0)
        return ours;
    return Math.max(ours ?? 0, theirs);
}

function tokensIn(span) {
    return (+span?.tokens_in || 0) + (+span?.tokens_out || 0);
}

function plural(count, one) {
    return `${amount(count)} ${one}${count === 1 ? "" : "s"}`;
}

function spanOf(label) {
    const said = String(label || "").toLowerCase();
    const hours = /(\d+)[ -]?h/.exec(said);
    if (hours)
        return +hours[1] * 60;
    return said.includes("week") ? 10080 : /today|day|daily/.test(said) ? 1440 : 0;
}

var CALLS = {
    fish: "line",
    cartesia: "line",
    groq: "clip",
    claude: "turn"
};

function spentIn(slot, flat) {
    return {
        cost: !flat && typeof slot.cost === "number" ? slot.cost : 0,
        tokens: +slot.tokens || 0
    };
}

function readUsage(body, days) {
    const got = parse(body);
    if (!got || !Array.isArray(got.services))
        return null;
    const now = +got.generated || Date.now() / 1000;
    const limitsOf = s => (s.limits || []).filter(l => l && l.max > 0 && l.used > 0).map(l => ({
                label: String(l.label).replace(/ used$/i, ""),
                share: Math.max(0, Math.min(1, 1 - (+l.fraction || 0))),
                resetsAt: l.resets_at ? new Date(l.resets_at * 1000).toISOString() : "",
                durationMins: l.resets_at ? spanOf(l.label) : 0,
                left: l.unit === "percent" ? "" : counted(Math.max(0, l.max - l.used), l.unit)
            }));
    const services = got.services.filter(s => s && s.status !== "off").map(s => {
        const span = s.window || s.month || {};
        const limits = limitsOf(s);
        const flat = s.cost_kind === "api value";
        const balance = s.balance && typeof s.balance.value === "number" && !limits.some(l => l.left) ? counted(s.balance.value, s.balance.unit) : "";
        return {
            id: String(s.id),
            name: String(s.name || s.id),
            status: String(s.status || "ok"),
            flat: flat,
            plan: flat ? +s.plan_month || 0 : 0,
            cost: costOver(s, days),
            tokens: tokensIn(span),
            calls: +span.calls || 0,
            counts: plural(+span.calls || 0, CALLS[s.id] || "call"),
            limits: limits,
            balance: balance,
            days: (s.history || []).map(d => Object.assign(spentIn(d, flat), {
                    day: String(d.day)
                })),
            hours: (s.hours || []).map(h => Object.assign(spentIn(h, flat), {
                    at: +h.at
                })),
            models: (s.models || []).map(m => ({
                        name: String(m.model || ""),
                        cost: !flat && typeof m.cost === "number" ? m.cost : null,
                        tokens: +m.tokens || 0,
                        calls: +m.calls || 0,
                        unpriced: m.unpriced !== 0
                    }))
        };
    }).filter(s => s.calls > 0 || s.cost > 0 || s.limits.length || s.status === "out");
    return {
        at: now * 1000,
        days: days,
        services: services
    };
}

function modelRows(service, metric) {
    if (metric === "tokens")
        return service.models.filter(m => m.tokens);
    if (service.flat)
        return [];
    const rest = (service.cost || 0) - service.models.reduce((sum, m) => sum + (m.cost || 0), 0);
    const unpriced = service.models.filter(m => m.unpriced);
    const listed = service.models.reduce((sum, m) => sum + m.calls, 0);
    if (rest > 0 && unpriced.length === 1 && listed >= service.calls)
        return service.models.map(m => m === unpriced[0] ? Object.assign({}, m, {
                cost: (m.cost || 0) + rest
            }) : m);
    return rest < 0.005 ? service.models : service.models.concat([
        {
            name: "Not split by model",
            cost: rest,
            tokens: 0,
            calls: 0
        }
    ]);
}

function slotsOf(shown, list, key) {
    const longest = shown.reduce((most, s) => s[list].length > most.length ? s[list] : most, []);
    return longest.map((slot, i) => {
        const parts = shown.map(s => ({
                    id: s.id,
                    name: s.name,
                    value: s[list][i]?.[key] || 0
                })).filter(p => p.value > 0);
        return {
            day: slot.day,
            at: slot.at,
            parts: parts,
            total: parts.reduce((sum, p) => sum + p.value, 0)
        };
    });
}

function usageView(usage, hidden, metric) {
    const key = metric === "tokens" ? "tokens" : "cost";
    const shown = (usage?.services ?? []).filter(s => hidden.indexOf(s.id) < 0);
    const total = shown.reduce((sum, s) => sum + (s[key] || 0), 0);
    const share = value => total > 0 ? value / total : 0;
    const models = [];
    for (const s of shown)
        for (const m of modelRows(s, key))
            models.push({
                id: s.id,
                name: m.name,
                cost: m.cost,
                tokens: m.tokens,
                calls: m.calls,
                share: share((key === "cost" ? m.cost : m.tokens) || 0)
            });
    const days = slotsOf(shown, "days", key);
    const hours = usage?.days === 1 ? slotsOf(shown, "hours", key) : [];
    const timed = hours.length > 0;
    const list = timed ? "hours" : "days";
    const unplaced = shown.reduce((sum, s) => sum + Math.max(0, (s[key] || 0) - s[list].reduce((placed, slot) => placed + (slot[key] || 0), 0)), 0);
    const today = days[days.length - 1]?.day;
    return {
        total: total,
        calls: shown.reduce((sum, s) => sum + s.calls, 0),
        plan: shown.reduce((sum, s) => sum + s.plan, 0),
        services: shown.slice().sort((a, b) => (key === "cost" ? b.plan - a.plan : 0) || (b[key] || 0) - (a[key] || 0)).map(s => Object.assign({}, s, {
                share: share(s[key] || 0)
            })),
        limited: shown.filter(s => s.limits.length || s.balance || s.status === "out"),
        hourly: usage?.days === 1,
        slots: (timed ? hours : days).map(slot => Object.assign(slot, {
                name: timed ? hourName(slot.at) : dayName(slot.day, today, days.length)
            })),
        chart: timed ? hourlyChart(hours) : dailyChart(days, today),
        unplaced: unplaced >= (key === "cost" ? 0.005 : 1) ? unplaced : 0,
        models: models.sort((a, b) => b.share - a.share || b.calls - a.calls)
    };
}

function two(value) {
    return String(value).padStart(2, "0");
}

function hourName(at) {
    const when = new Date(at * 1000);
    return `${two(when.getHours())}:${two(when.getMinutes())}`;
}

function chartOf(points, ticks) {
    const sums = {};
    const names = {};
    let peak = 0;
    let least = Infinity;
    for (const point of points)
        for (const part of point.parts) {
            sums[part.id] = (sums[part.id] || 0) + part.value;
            names[part.id] = part.name;
            peak = Math.max(peak, part.value);
            least = Math.min(least, part.value);
        }
    return {
        points: points,
        ticks: ticks,
        lines: Object.keys(sums).sort((a, b) => sums[b] - sums[a]).map(id => ({
                    id: id,
                    name: names[id]
                })),
        peak: peak,
        least: peak > 0 ? least : 0
    };
}

function hourlyChart(hours) {
    const start = hours[0].at;
    const sameMidnight = new Date(start * 1000).getHours() === 0;
    const at = hour => sameMidnight ? new Date(start * 1000).setHours(hour, 0, 0, 0) / 1000 : start + hour * 3600;
    const length = at(24) - start;
    return chartOf(hours.map((hour, i) => ({
                x: (hour.at + 1800 - start) / length,
                name: `${hourName(hour.at)} to ${i === hours.length - 1 ? "now" : hourName(hour.at + 3600)}`,
                parts: hour.parts,
                total: hour.total
            })), [0, 6, 12, 18, 24].map(hour => ({
                x: (at(hour) - start) / length,
                text: hour === 24 && sameMidnight ? "24:00" : hourName(at(hour))
            })));
}

function dailyChart(days, today) {
    if (days.length < 2)
        return chartOf([], []);
    const points = days.map((day, i) => ({
                x: i / (days.length - 1),
                name: dayName(day.day, today, days.length),
                parts: day.parts,
                total: day.total
            }));
    return chartOf(points, points.map(p => ({
                x: p.x,
                text: p.name
            })));
}

function ticksThatFit(ticks, room) {
    const every = Math.ceil(ticks.length / Math.max(1, room));
    return ticks.filter((tick, i) => (ticks.length - 1 - i) % every === 0);
}

var ZERO_GAP = 0.6;

function decadeText(power, metric) {
    const value = Math.pow(10, power);
    if (metric !== "tokens")
        return `$${power < 0 ? value.toFixed(Math.max(2, -power)) : value}`;
    const unit = [[1e9, "B"], [1e6, "M"], [1e3, "k"]].find(u => value >= u[0]) ?? [1, ""];
    return `${value / unit[0]}${unit[1]}`;
}

function heightOn(value, scale) {
    return value > 0 ? (Math.log10(value) - scale.low + ZERO_GAP) / (scale.high - scale.low + ZERO_GAP) : 0;
}

function logScale(chart, metric) {
    if (!(chart.peak > 0))
        return {
            low: 0,
            high: 0,
            marks: []
        };
    const low = Math.floor(Math.log10(chart.least) + 1e-9);
    const high = Math.max(low + 1, Math.ceil(Math.log10(chart.peak) - 1e-9));
    const scale = {
        low: low,
        high: high
    };
    const decades = Array.from({
        length: high - low + 1
    }, (_, i) => ({
                value: Math.pow(10, low + i),
                text: decadeText(low + i, metric)
            }));
    scale.marks = [
        {
            value: 0,
            text: "0"
        }
    ].concat(decades).map(mark => Object.assign(mark, {
            at: heightOn(mark.value, scale)
        }));
    return scale;
}

function plotLines(chart, scale) {
    return chart.lines.map(line => {
        const values = chart.points.map(point => point.parts.find(p => p.id === line.id)?.value ?? 0);
        return {
            id: line.id,
            name: line.name,
            values: values,
            heights: values.map(value => heightOn(value, scale)),
            runs: runsOf(values.length, i => values[i] > 0 || values[i + 1] > 0)
        };
    });
}

function runsOf(count, joins) {
    const runs = [];
    for (let i = 0; i + 1 < count; i++) {
        if (!joins(i))
            continue;
        const run = runs[runs.length - 1];
        if (run && run[run.length - 1] === i)
            run.push(i + 1);
        else
            runs.push([i, i + 1]);
    }
    return runs;
}

function figure(value, metric) {
    return metric === "tokens" ? amount(value) : money(value);
}

function exact(value, metric) {
    if (metric !== "tokens" && value > 0 && value < 0.01)
        return `$${value.toFixed(1 - Math.floor(Math.log10(value)))}`;
    return figure(value, metric);
}

function monthly(plan) {
    return plan > 0 ? `$${Number.isInteger(plan) ? plan : plan.toFixed(2)} a month` : "Subscription";
}

function shareText(share) {
    return share > 0 && share < 0.01 ? "< 1%" : `${Math.round(share * 100)}%`;
}

function toggled(list, id) {
    return list.indexOf(id) >= 0 ? list.filter(x => x !== id) : list.concat([id]);
}

function filterLabel(services, hidden) {
    const shown = services.filter(s => hidden.indexOf(s.id) < 0);
    if (shown.length === services.length)
        return "All services";
    return shown.length === 1 ? shown[0].name : shown.length ? `${shown.length} services` : "No services";
}

function readUsageChoice(text) {
    const got = parse(text) || {};
    return {
        metric: ["cost", "tokens", "limits"].indexOf(got.metric) >= 0 ? got.metric : "limits",
        days: [1, 7, 30, 90].indexOf(got.days) >= 0 ? got.days : 30,
        hidden: Array.isArray(got.hidden) ? got.hidden.map(String) : []
    };
}

function dayName(day, today, among) {
    if (day === today)
        return "Today";
    const at = new Date(`${day}T12:00:00`);
    if (among > 14)
        return `${at.getDate()} ${["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][at.getMonth()]}`;
    return `${["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][at.getDay()]} ${at.getDate()}`;
}
