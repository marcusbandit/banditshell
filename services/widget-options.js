.pragma library

function gridKey(key, column, row) {
    return key + "." + column + "." + row;
}

function entries(rows) {
    var out = [];
    for (var i = 0; i < (rows || []).length; i++) {
        var row = rows[i];
        if (!row || typeof row.key !== "string")
            continue;
        if (row.kind === "toggle")
            out.push({ key: row.key, value: !!row.value });
        else if (row.kind === "choice")
            out.push({ key: row.key, value: row.value, choices: (row.choices || []).map(function (c) { return c.value; }) });
        else if (row.kind === "grid")
            for (var r = 0; r < (row.rows || []).length; r++)
                for (var c = 0; c < (row.columns || []).length; c++) {
                    var line = row.rows[r];
                    var column = row.columns[c].key;
                    out.push({ key: gridKey(row.key, column, line.key), value: !!(line.value && line.value[column]) });
                }
    }
    return out;
}

function fits(entry, value) {
    if (entry.choices)
        return entry.choices.indexOf(value) >= 0;
    return typeof value === typeof entry.value;
}

function resolve(rows, stored) {
    var saved = stored && typeof stored === "object" ? stored : {};
    var out = {};
    var list = entries(rows);
    for (var i = 0; i < list.length; i++) {
        var entry = list[i];
        var has = Object.prototype.hasOwnProperty.call(saved, entry.key);
        out[entry.key] = has && fits(entry, saved[entry.key]) ? saved[entry.key] : entry.value;
    }
    return out;
}

function cleanStore(disk) {
    var out = {};
    if (!disk || typeof disk !== "object" || Array.isArray(disk))
        return out;
    for (var widget in disk) {
        var values = disk[widget];
        if (!values || typeof values !== "object" || Array.isArray(values))
            continue;
        var kept = {};
        for (var key in values) {
            var v = values[key];
            if (typeof v === "boolean" || typeof v === "string" || typeof v === "number" && isFinite(v))
                kept[key] = v;
        }
        out[widget] = kept;
    }
    return out;
}

function withOption(store, widget, key, value) {
    var out = {};
    for (var w in store || {})
        out[w] = store[w];
    var values = {};
    for (var k in out[widget] || {})
        values[k] = out[widget][k];
    values[key] = value;
    out[widget] = values;
    return out;
}
