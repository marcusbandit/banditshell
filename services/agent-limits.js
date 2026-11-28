.pragma library

var PROVIDER_ORDER = ["claude", "antigravity", "codex"];

var PROVIDER_META = {
    claude: { name: "Claude" },
    antigravity: { name: "Antigravity" },
    codex: { name: "Codex" }
};

function enabledProviders(cfg) {
    if (!cfg)
        return [];
    var list = [];
    for (var i = 0; i < PROVIDER_ORDER.length; i++) {
        var id = PROVIDER_ORDER[i];
        if (cfg[id])
            list.push(id);
    }
    return list;
}

function parseOutput(text) {
    if (!text || typeof text !== "string")
        return [];
    var trimmed = text.trim();
    if (!trimmed)
        return [];
    try {
        var parsed = JSON.parse(trimmed);
        return Array.isArray(parsed.providers) ? parsed.providers : [];
    } catch (e) {
        return [];
    }
}

function mergeReadings(previous, incoming, wanted) {
    var prevById = {};
    for (var i = 0; i < (previous || []).length; i++)
        prevById[previous[i].id] = previous[i];
    var nextById = {};
    for (var j = 0; j < (incoming || []).length; j++)
        nextById[incoming[j].id] = incoming[j];

    var out = [];
    for (var k = 0; k < wanted.length; k++) {
        var id = wanted[k];
        var fresh = nextById[id];
        var old = prevById[id];
        if (fresh && (!fresh.error || (fresh.primary && fresh.primary.length > 0)))
            out.push(fresh);
        else if (old && old.primary && old.primary.length > 0)
            out.push({
                id: old.id,
                name: old.name,
                primary: old.primary,
                extra: old.extra || [],
                error: fresh ? (fresh.error || "") : "",
                at: old.at || 0
            });
        else if (fresh)
            out.push(fresh);
    }
    return out;
}

function remainingPercent(usedPercent) {
    var n = Number(usedPercent);
    if (!isFinite(n))
        return 0;
    return Math.round(Math.max(0, Math.min(100, 100 - n)));
}

function remainingFraction(usedPercent) {
    var n = Number(usedPercent);
    if (!isFinite(n))
        return 0;
    return Math.max(0, Math.min(1, (100 - n) / 100));
}

function paceFraction(resetsAt, durationMins, nowMs) {
    if (!resetsAt || !durationMins || durationMins <= 0)
        return -1;
    var resetMs = Date.parse(resetsAt);
    if (!isFinite(resetMs))
        return -1;
    var durationMs = durationMins * 60000;
    var leftMs = resetMs - nowMs;
    if (leftMs <= 0)
        return 0;
    if (leftMs >= durationMs)
        return 1;
    return Math.max(0, Math.min(1, leftMs / durationMs));
}

function formatReset(resetsAt, nowMs) {
    if (!resetsAt)
        return "";
    var resetMs = Date.parse(resetsAt);
    if (!isFinite(resetMs))
        return "";
    return formatMinutes(Math.floor(Math.max(0, resetMs - nowMs) / 60000));
}

function formatMinutes(totalMins) {
    var days = Math.floor(totalMins / 1440);
    var hours = Math.floor((totalMins % 1440) / 60);
    var mins = totalMins % 60;
    if (days > 0)
        return days + "d " + hours + "h";
    if (hours > 0)
        return hours + "h " + mins + "m";
    return Math.max(1, mins) + "m";
}

function paceNote(share, pace, durationMins) {
    var s = Number(share);
    var p = Number(pace);
    var d = Number(durationMins);
    if (!isFinite(s) || !isFinite(p) || p < 0 || !(d > 0))
        return null;
    var mins = Math.round((p - s) * d);
    if (Math.abs(mins) < 5)
        return { kind: "even", time: "" };
    return { kind: mins > 0 ? "ahead" : "behind", time: formatMinutes(Math.abs(mins)) };
}

function compactEntries(providers) {
    var out = [];
    for (var i = 0; i < (providers || []).length; i++) {
        var p = providers[i];
        var primary = p.primary || [];
        if (primary.length === 0)
            continue;
        out.push({
            id: p.id,
            name: p.name || (PROVIDER_META[p.id] ? PROVIDER_META[p.id].name : p.id),
            windows: primary
        });
    }
    return out;
}

var BAR_HEIGHTS = {
    small: { rail: 48, full: 36 },
    normal: { rail: 76, full: 56 },
    tall: { rail: 112, full: 80 },
    huge: { rail: 156, full: 110 }
};

function barHeight(size, rail) {
    var entry = BAR_HEIGHTS[size] || BAR_HEIGHTS.tall;
    return rail ? entry.rail : entry.full;
}

function fetchDue(triedAt, nowMs, ttlMs, missing) {
    var since = nowMs - Number(triedAt || 0);
    if (!(since >= 0))
        return true;
    return since >= (missing ? 30000 : ttlMs);
}

function missingReading(providers, wanted, asked, nowMs, ttlMs) {
    var byId = {};
    for (var i = 0; i < (providers || []).length; i++)
        byId[providers[i].id] = providers[i];
    var tried = {};
    for (var k = 0; k < (asked || []).length; k++)
        tried[asked[k]] = true;
    for (var j = 0; j < (wanted || []).length; j++) {
        var id = wanted[j];
        if (tried[id])
            continue;
        var reading = byId[id];
        if (!reading || !(nowMs - Number(reading.at || 0) < ttlMs))
            return true;
    }
    return false;
}

function readStore(text) {
    try {
        var kept = JSON.parse(text);
        var list = Array.isArray(kept.providers) ? kept.providers : [];
        var providers = [];
        for (var i = 0; i < list.length; i++)
            if (list[i] && typeof list[i] === "object" && typeof list[i].id === "string")
                providers.push(list[i]);
        return {
            triedAt: Number(kept.triedAt) || 0,
            fetchedAt: Number(kept.fetchedAt) || 0,
            asked: Array.isArray(kept.asked) ? kept.asked.filter(function (id) { return typeof id === "string"; }) : [],
            providers: providers
        };
    } catch (e) {
        return { triedAt: 0, fetchedAt: 0, asked: [], providers: [] };
    }
}

function hasData(reading) {
    return !!(reading && reading.primary && reading.primary.length > 0);
}

function keepReadings(previous, incoming, nowMs) {
    var stamped = [];
    for (var n = 0; n < (incoming || []).length; n++) {
        var entry = incoming[n];
        if (!entry || typeof entry.id !== "string")
            continue;
        if (hasData(entry)) {
            var copy = {};
            for (var key in entry)
                copy[key] = entry[key];
            copy.at = nowMs;
            entry = copy;
        }
        stamped.push(entry);
    }
    incoming = stamped;
    var ids = [];
    var seen = {};
    var all = (previous || []).concat(incoming);
    for (var i = 0; i < all.length; i++)
        if (all[i] && !seen[all[i].id]) {
            seen[all[i].id] = true;
            ids.push(all[i].id);
        }
    return mergeReadings(previous, incoming, ids);
}

function pickReadings(readings, wanted) {
    var byId = {};
    for (var i = 0; i < (readings || []).length; i++)
        byId[readings[i].id] = readings[i];
    var out = [];
    for (var j = 0; j < (wanted || []).length; j++)
        if (byId[wanted[j]])
            out.push(byId[wanted[j]]);
    return out;
}
