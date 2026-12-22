.pragma library
.import "catalogue.js" as Catalogue
.import "places.js" as Places

const KINDS = ["toggle", "seg", "choice", "slider", "step"];
const KEPT_BACK = ["sourceEdits", "startup", "restore", "hotspot"];

const SYSTEM = [
    "You change settings of a desktop shell for its user.",
    "You get a JSON list of settings and one request.",
    "Answer with one JSON object and nothing else: {\"changes\":[{\"key\":\"...\",\"value\":...}],\"say\":\"...\"}.",
    "Use only keys from the list. A toggle takes true or false. A setting with options takes one of the option values exactly. A setting with min and max takes a number between them.",
    "Change as few settings as the request needs. If it asks a question or nothing in the list fits, leave changes empty and answer in say.",
    "Keep say under 90 characters."
].join("\n");

function reachable(row, s) {
    return !!row.k && KINDS.indexOf(row.kind) >= 0 && KEPT_BACK.indexOf(row.k) < 0 && !row.k.startsWith("scr:") && !row.ro
        && Catalogue.present(row, s) && Catalogue.present(row.group, s) && !(row.dis && row.dis(s)) && Catalogue.val(row.held, s) == null;
}

function choicesOf(row, s) {
    const gone = Catalogue.val(row.unavailable, s) || [];
    return Catalogue.options(row, s).filter(o => !gone.some(u => Catalogue.same(u, o[0])));
}

function describe(row, s) {
    const home = Places.homeOf(row);
    const out = {
        key: row.k,
        name: `${home ? `${home.place.name}, ` : ""}${home && home.section ? `${home.section.title}, ` : ""}${Catalogue.labelOf(row)}`,
        now: s.v(row.k)
    };
    if (row.kind === "seg" || row.kind === "choice")
        out.options = choicesOf(row, s).slice(0, 40).map(o => Catalogue.same(o[0], o[1]) ? o[0] : { value: o[0], name: o[1] });
    if (row.kind === "slider" || row.kind === "step") {
        out.min = Catalogue.val(row.min, s);
        out.max = Catalogue.val(row.max, s);
    }
    return out;
}

function prompt(text, rows, s) {
    const seen = {};
    const list = [];
    for (const row of rows) {
        if (seen[row.k] || !reachable(row, s))
            continue;
        seen[row.k] = true;
        list.push(describe(row, s));
    }
    return `Settings:\n${list.map(x => JSON.stringify(x)).join("\n")}\n\nRequest: ${text}`;
}

function parse(text) {
    const raw = String(text || "");
    const from = raw.indexOf("{");
    const to = raw.lastIndexOf("}");
    if (from < 0 || to <= from)
        return null;
    try {
        const got = JSON.parse(raw.slice(from, to + 1));
        return got && typeof got === "object" ? got : null;
    } catch (e) {
        return null;
    }
}

function fitted(row, value, s) {
    if (row.kind === "toggle")
        return typeof value === "boolean" ? value : undefined;
    if (row.kind === "seg" || row.kind === "choice") {
        const hit = choicesOf(row, s).find(o => Catalogue.same(o[0], value));
        return hit ? hit[0] : undefined;
    }
    if (typeof value !== "number" || !isFinite(value))
        return undefined;
    const min = Catalogue.val(row.min, s);
    const step = row.step || 1;
    const snapped = min + Math.round((value - min) / step) * step;
    return Math.max(min, Math.min(Catalogue.val(row.max, s), Math.round(snapped * 1e6) / 1e6));
}

function read(text, s) {
    const got = parse(text);
    if (!got)
        return null;
    const changes = [];
    for (const c of Array.isArray(got.changes) ? got.changes : []) {
        const row = c && Object.prototype.hasOwnProperty.call(Catalogue.ROW_BY_KEY, c.key) ? Catalogue.ROW_BY_KEY[c.key] : null;
        const value = row && reachable(row, s) ? fitted(row, c.value, s) : undefined;
        if (value !== undefined && !Catalogue.same(value, s.v(c.key)))
            changes.push({ key: c.key, value });
    }
    return { changes, say: typeof got.say === "string" ? got.say.trim().slice(0, 160) : "" };
}
