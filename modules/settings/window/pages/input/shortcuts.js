.pragma library
.import "../../../boards.js" as Boards

const MODS = { 1: "shift", 4: "ctrl", 8: "alt", 64: "super" };

function parts(combo) {
    return String(combo ?? "").split(" ").filter(Boolean).map(Boards.keyName);
}

function chordOf(combo) {
    return parts(combo).sort().join(" ");
}

function namesOf(cell) {
    if (cell.mod)
        return [MODS[cell.mod]];
    return (cell.syms?.length ? cell.syms : [cell.cap]).filter(Boolean).map(Boards.keyName);
}

function table(combos) {
    const out = {};
    for (const combo of combos)
        for (const part of parts(combo))
            out[part] = true;
    return out;
}

function named(names) {
    const out = {};
    for (const name of names)
        out[name] = true;
    return out;
}

function forFiles(combo) {
    return String(combo ?? "").split(" ").map(part => Boards.keyName(part).length === 1 ? Boards.keyName(part) : part).join(" ");
}

function found(list, query, held) {
    const words = String(query ?? "").toLowerCase().split(/[\s+]+/).filter(Boolean);
    return list.filter(entry => {
        const keys = parts(entry.combo);
        if (!held.every(k => keys.includes(k)))
            return false;
        const said = entry.name.toLowerCase();
        return words.every(w => said.includes(w) || keys.some(k => k.startsWith(w)));
    });
}

function clash(list, entry, combo) {
    const chord = chordOf(combo);
    if (!chord)
        return null;
    return list.find(other => other.id !== entry.id && (other.mode ?? "") === (entry.mode ?? "") && chordOf(other.combo) === chord) ?? null;
}

function toggled(held, name) {
    return held.includes(name) ? held.filter(k => k !== name) : held.concat([name]);
}
