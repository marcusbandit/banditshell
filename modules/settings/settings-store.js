.pragma library

const LISTED = 30;

function same(a, b) {
    return JSON.stringify(a) === JSON.stringify(b);
}

function mergeTable(before, mine, theirs) {
    const out = Object.assign({}, theirs);
    for (const key of new Set(Object.keys(before).concat(Object.keys(mine)))) {
        if (same(before[key], mine[key]))
            continue;
        if (mine[key] === undefined)
            delete out[key];
        else
            out[key] = mine[key];
    }
    return out;
}

function mergeChanges(before, mine, theirs) {
    const has = (list, change) => list.some(other => same(other, change));
    const added = mine.filter(change => !has(before, change));
    const kept = theirs.filter(change => !has(before, change) || has(mine, change));
    return added.concat(kept.filter(change => !has(added, change))).sort((a, b) => b.t - a.t).slice(0, LISTED);
}

function merge(before, mine, theirs) {
    return {
        planned: mergeTable(before.planned, mine.planned, theirs.planned),
        ui: mergeTable(before.ui, mine.ui, theirs.ui),
        changes: mergeChanges(before.changes, mine.changes, theirs.changes)
    };
}

function parse(text) {
    try {
        const data = JSON.parse(text);
        return data && typeof data === "object" ? data : null;
    } catch (e) {
        return null;
    }
}

function read(text) {
    const data = parse(text);
    return data && { planned: data.planned ?? {}, ui: data.ui ?? {}, changes: data.changes ?? [] };
}
