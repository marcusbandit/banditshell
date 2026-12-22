.pragma library

function cleanAlias(text) {
    return String(text || "").trim().toLowerCase().replace(/\s+/g, " ");
}

function aliasTarget(aliases, text) {
    const said = cleanAlias(text);
    return said && aliases && Object.prototype.hasOwnProperty.call(aliases, said) && !aliases[said].off ? aliases[said].id || "" : "";
}

function aliasHolder(aliases, alias, id, exists) {
    const said = cleanAlias(alias);
    if (!said || !aliases || !Object.prototype.hasOwnProperty.call(aliases, said))
        return "";
    const held = aliases[said];
    if (held.id === id || exists && !exists(held.id))
        return "";
    return held.label || held.id || said;
}

function aliasesById(aliases) {
    const out = {};
    for (const alias of Object.keys(aliases || {}))
        if (!aliases[alias].off)
            out[aliases[alias].id] = alias;
    return out;
}

function withAlias(aliases, id, alias, label) {
    const out = {};
    for (const key of Object.keys(aliases || {}))
        if (aliases[key].id !== id)
            out[key] = aliases[key];
    const said = cleanAlias(alias);
    if (said)
        out[said] = {
            id: id,
            label: label || id
        };
    return out;
}
