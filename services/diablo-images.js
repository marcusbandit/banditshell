.pragma library

var MARK = "\ufffc";
var PASTED = /^pasted-\d{8}-\d{6}-\d+(\.\w+)$/;
var NAME_LENGTH = 100;
var BLANKS = /[\u00a0\u1680\u2000-\u200a\u202f\u205f\u3000]/g;
var UNSEEN = /[\u00ad\u061c\u180e\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff\ue000-\uf8ff]/g;

function labelFor(name, taken) {
    const clean = String(name || "").replace(PASTED, "image$1").replace(BLANKS, " ").replace(UNSEEN, "").replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029\ufffc<>:"|?*\\\/\[\]]/g, "").replace(/^[\s.]+|[\s.]+$/g, "") || "file";
    const dot = clean.lastIndexOf(".");
    const ext = dot > 0 ? clean.slice(dot).slice(0, 12).replace(/[\ud800-\udbff]$/, "") : "";
    const stem = (dot > 0 ? clean.slice(0, dot) : clean).slice(0, NAME_LENGTH).replace(/[\ud800-\udbff]$/, "");
    const used = taken || [];
    let label = stem + ext;
    for (let n = 2; used.indexOf(label) >= 0; n++)
        label = `${stem}-${n}${ext}`;
    return label;
}

function keyOf(file) {
    return String(file.key || file.id || file.name);
}

function markOf(name) {
    return `[${name}]`;
}

function pieces(text, files) {
    const said = String(text || "");
    const known = (files || []).filter(f => f && f.name);
    const out = [];
    let from = 0;
    let at = said.indexOf("[");
    while (at >= 0) {
        const file = known.find(f => said.startsWith(markOf(f.name), at));
        if (file) {
            if (at > from)
                out.push({ text: said.slice(from, at), file: null });
            out.push({ text: "", file: file });
            from = at + markOf(file.name).length;
        }
        at = said.indexOf("[", file ? from : at + 1);
    }
    if (from < said.length)
        out.push({ text: said.slice(from), file: null });
    return out;
}

function linked(text, files) {
    const out = [];
    pieces(text, files).forEach(p => {
        if (p.file && out.indexOf(p.file) < 0)
            out.push(p.file);
    });
    return out;
}

function quoted(text) {
    return (String(text || "").match(/\[[^\[\]\n]+\]/g) || []).map(m => m.slice(1, -1));
}

function headOf(text, files) {
    const parts = pieces(text, files);
    let length = 0;
    for (let i = 0; i < parts.length && (parts[i].file || !parts[i].text.trim()); i++)
        length += parts[i].file ? markOf(parts[i].file.name).length : parts[i].text.length;
    const said = String(text || "");
    return said.slice(0, length + said.slice(length).search(/\S|$/));
}

function unmarked(text, files) {
    return String(text || "").slice(headOf(text, files).length);
}

function rewritten(text, tiles) {
    return tiles.filter(t => t.linked).map(t => `${markOf(t.name)} `).join("") + text;
}

function urlOf(path) {
    return path ? `file://${path.split("/").map(encodeURIComponent).join("/")}` : "";
}

function standing(pool, text) {
    const loose = pool.filter(t => !t.linked);
    return linked(text, pool.filter(t => t.linked)).concat(loose);
}

function ordered(files, text) {
    const first = linked(text, files);
    return first.concat((files || []).filter(f => first.indexOf(f) < 0));
}

function escaped(text) {
    return String(text).replace(/\ufffc/g, "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\r\n|[\r\n\u2028\u2029]/g, "<br>");
}

function imageTag(file, blank, width, height) {
    return `<img src="${blank}#${encodeURIComponent(keyOf(file))}" width="${Math.ceil(width)}" height="${Math.ceil(height)}">`;
}

function html(parts, blank, widthOf, height) {
    const body = parts.map(p => p.file ? imageTag(p.file, blank, widthOf(p.file), height) : escaped(p.text)).join("");
    return `<span style="white-space: pre-wrap;">${body}</span>`;
}

function keysIn(markup) {
    const out = [];
    const finder = /<img [^>]*src="[^"#]*#([^"]*)"/g;
    let hit = finder.exec(markup);
    while (hit) {
        out.push(decodeURIComponent(hit[1]));
        hit = finder.exec(markup);
    }
    return out;
}

function spots(plain, keys) {
    const out = [];
    let at = plain.indexOf(MARK);
    while (at >= 0) {
        out.push({ at: at, key: keys[out.length] || "" });
        at = plain.indexOf(MARK, at + 1);
    }
    return out;
}

function written(plain, found, names) {
    let n = 0;
    return String(plain).replace(/[\u2028\u2029]/g, "\n").replace(/\u00a0/g, " ").replace(/\ufffc/g, () => {
        const name = names[(found[n++] || {}).key];
        return name ? markOf(name) : "";
    });
}

function padded(before, after) {
    return {
        before: before && !/\s/.test(before) ? " " : "",
        after: after === " " || after === "\t" ? "" : " "
    };
}

function rejoin(draft, files, taken) {
    const used = (taken || []).slice();
    const renamed = {};
    const out = files.map(f => {
        const name = labelFor(f.name || String(f.path).split("/").pop(), used);
        used.push(name);
        if (f.name && !renamed[f.name])
            renamed[f.name] = name;
        return { path: f.path, name: name, id: f.id || "" };
    });
    const parts = pieces(draft, files.filter(f => f.name));
    return {
        files: out,
        draft: parts.map(p => p.file ? markOf(renamed[p.file.name]) : p.text).join("")
    };
}

function remember(known, id, path, limit) {
    const rows = known.filter(r => r.id !== id).concat([{ id: id, path: path }]);
    return rows.slice(Math.max(0, rows.length - limit));
}

function readRemembered(text) {
    try {
        const got = JSON.parse(text);
        return Array.isArray(got) ? got.filter(r => r && typeof r.id === "string" && typeof r.path === "string") : [];
    } catch (e) {
        return [];
    }
}

function readWhere(text) {
    try {
        const got = JSON.parse(text);
        return got.path && got.host ? `${got.host}:${got.path}` : "";
    } catch (e) {
        return "";
    }
}

function ofBlock(block, index) {
    return {
        key: `block ${index}`,
        id: String(block.file || ""),
        name: String(block.caption || "Image"),
        url: String(block.url || ""),
        path: ""
    };
}
