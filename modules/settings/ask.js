.pragma library
.import "catalogue.js" as Catalogue
.import "places.js" as Places

const FILLER = "a an and be can change for i in is it its make more less my of on please set should so that the this to too turn want with you".split(" ");

const SYNONYMS = Object.assign(Object.create(null), {
    bigger: ["size", "width", "height", "scale"], larger: ["size", "width", "scale"], smaller: ["size", "width", "scale"], wider: ["width"], thinner: ["width"],
    louder: ["volume"], quieter: ["volume"], brighter: ["level", "brightness"], darker: ["dark", "level"], faster: ["speed", "rate"], slower: ["speed", "rate"],
    monitor: ["screen"], monitors: ["screens"], font: ["text"], picture: ["wallpaper"], background: ["wallpaper"], corners: ["rounding"], round: ["rounding"], rounder: ["rounding"],
    popups: ["notifications"], popup: ["notifications"], colour: ["colours", "theme"], color: ["colours", "theme", "colour"], music: ["playing"], sleep: ["sleep", "suspend"]
});

let index = null;

function words(text) {
    return String(text || "").toLowerCase().split(/[^a-z0-9\u00c0-\uffff]+/).filter(Boolean);
}

function asked(text) {
    const all = words(text);
    const kept = all.filter(w => FILLER.indexOf(w) < 0);
    return kept.length ? kept : all;
}

function build() {
    const out = [];
    for (const row of Catalogue.ROWS) {
        const home = Places.homeOf(row);
        const label = Catalogue.labelOf(row);
        if (!home || !label || row.kind === "fact" && !row.k)
            continue;
        out.push({
            row,
            label,
            place: home.place,
            where: words(`${home.place.name} ${home.place.id} ${home.place.kw || ""}`),
            name: words(`${label} ${home.section ? home.section.title : ""}`),
            more: words(`${row.kw || ""} ${Array.isArray(row.o) ? row.o.map(o => Array.isArray(o) ? o[1] : o).join(" ") : ""}`),
            plain: words(label).join(" "),
            top: home.section ? 0 : 1.2
        });
    }
    return out;
}

function every() {
    index = index || build();
    return index;
}

function hitFor(page, key) {
    return every().find(e => e.row.page === page && (e.row.k || e.label) === key) || null;
}

function hit(list, word) {
    let best = 0;
    for (const w of list) {
        if (w === word)
            return 1;
        if (word.length > 1 && w.startsWith(word))
            best = Math.max(best, 0.75);
        else if (word.length > 4 && w.length > 3 && word.startsWith(w))
            best = Math.max(best, 0.6);
    }
    return best;
}

function scoreWord(entry, word) {
    const single = word.length > 3 && word.endsWith("s") ? [[word.slice(0, -1), 0.95]] : [];
    const forms = [[word, 1]].concat(single, (SYNONYMS[word] || []).map(w => [w, 0.8]));
    let best = 0;
    for (const [form, weight] of forms) {
        const name = hit(entry.name, form) * 3;
        const where = hit(entry.where, form) * 2.4;
        const more = hit(entry.more, form) * 1.8;
        best = Math.max(best, (Math.max(name, where, more) + 0.2 * Math.min(name, where)) * weight);
    }
    return best;
}

function search(text, most, present) {
    const want = asked(text);
    if (!want.length)
        return [];
    const found = [];
    for (const entry of every()) {
        if (present && !present(entry.row))
            continue;
        const scores = want.map(w => scoreWord(entry, w));
        const met = scores.filter(s => s > 0).length;
        if (!met || met < Math.ceil(want.length / 2))
            continue;
        found.push({
            row: entry.row,
            label: entry.label,
            place: entry.place,
            score: scores.reduce((a, b) => a + b, 0) * (met / want.length) + entry.top + (entry.plain === want.join(" ") ? 2 : 0)
        });
    }
    found.sort((a, b) => b.score - a.score);
    const floor = found.length ? found[0].score * 0.62 : 0;
    return found.filter(f => f.score >= floor).slice(0, most);
}
