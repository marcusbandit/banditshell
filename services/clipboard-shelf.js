.pragma library

function identity(e) {
    if (e.file)
        return "file:" + e.file;
    if ((e.paths || []).length)
        return "paths:" + e.paths.join("\u0000");
    return "text:" + (e.text || "");
}

function recopied(entry, had) {
    entry.id = had.id;
    entry.pinned = had.pinned;
    entry.app = had.app || entry.app;
    if (had.html && !entry.html)
        entry.html = had.html;
    return entry;
}

function shelve(entries) {
    var all = entries || [];
    return {
        kind: "clear",
        before: all.map(function (e) {
            return {
                id: e.id,
                recorded: e.recorded
            };
        }),
        entries: all.filter(function (e) {
            return !e.pinned;
        })
    };
}

function removal(entries, entry, shelf) {
    var before = shelf ? shelf.before.slice() : (entries || []).map(function (e) {
        return {
            id: e.id,
            recorded: e.recorded
        };
    });
    var known = before.some(function (b) {
        return b.id === entry.id;
    });
    if (!known)
        before.unshift({
            id: entry.id,
            recorded: entry.recorded
        });
    return {
        kind: "delete",
        before: before,
        entries: (shelf ? shelf.entries : []).concat([entry])
    };
}

function kept(entries) {
    return (entries || []).filter(function (e) {
        return e.pinned;
    });
}

function restored(current, shelf) {
    var at = {};
    shelf.before.forEach(function (b, i) {
        at[b.id] = {
            index: i,
            recorded: b.recorded
        };
    });
    var taken = {};
    var fresh = [];
    var old = [];
    current.forEach(function (e) {
        taken[identity(e)] = true;
        var was = at[e.id];
        if (was && was.recorded === e.recorded)
            old.push(e);
        else
            fresh.push(e);
    });
    shelf.entries.forEach(function (e) {
        var key = identity(e);
        if (at[e.id] && !taken[key]) {
            taken[key] = true;
            old.push(e);
        }
    });
    old.sort(function (a, b) {
        return at[a.id].index - at[b.id].index;
    });
    return fresh.concat(old);
}

function scan(text) {
    var s = String(text || "");
    var key = s.indexOf('"entries"');
    var open = key < 0 ? -1 : s.indexOf("[", key);
    var found = [];
    var seen = 0;
    if (open < 0)
        return {
            found: found,
            seen: seen
        };
    var depth = 0;
    var start = -1;
    var quoted = false;
    var escaped = false;
    for (var i = open + 1; i < s.length; i++) {
        var c = s[i];
        if (quoted) {
            if (escaped)
                escaped = false;
            else if (c === "\\")
                escaped = true;
            else if (c === '"')
                quoted = false;
            continue;
        }
        if (c === '"') {
            quoted = true;
        } else if (c === "{") {
            if (depth === 0) {
                start = i;
                seen++;
            }
            depth++;
        } else if (c === "}") {
            depth--;
            if (depth < 0)
                break;
            if (depth === 0 && start >= 0) {
                try {
                    var e = JSON.parse(s.slice(start, i + 1));
                    if (e && typeof e === "object" && !Array.isArray(e))
                        found.push(e);
                } catch (err) {}
                start = -1;
            }
        } else if (c === "]" && depth === 0) {
            break;
        }
    }
    return {
        found: found,
        seen: seen
    };
}

function salvage(text) {
    return scan(text).found;
}

function seen(text) {
    return scan(text).seen;
}

var BACKUP = [
    'umask 077',
    'dest="$1.damaged-$2"',
    'n=1',
    'while [ -e "$dest" ]; do n=$((n + 1)); dest="$1.damaged-$2-$n"; done',
    'cp -- "$1" "$dest" && cmp -s -- "$1" "$dest" && printf "%s\\n" "$dest"'
].join("\n");

function two(n) {
    return (n < 10 ? "0" : "") + n;
}

function stamp(when) {
    return "" + when.getFullYear() + two(when.getMonth() + 1) + two(when.getDate()) + "-" + two(when.getHours()) + two(when.getMinutes()) + two(when.getSeconds());
}

function backupCommand(path, when) {
    return ["sh", "-c", BACKUP, "sh", path, stamp(when)];
}
