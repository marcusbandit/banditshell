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

function paceWords(note) {
    if (!note)
        return "";
    if (note.kind === "ahead")
        return "Take a break for " + note.time;
    if (note.kind === "behind")
        return "You wasted " + note.time;
    return "Right on pace";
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

function minutesOr(value, fallback) {
    var n = value === undefined || value === null ? NaN : Number(value);
    return Math.max(1, isFinite(n) ? n : fallback);
}

function providerTtl(id, cfg) {
    var minutes = minutesOr(cfg && cfg.minutes, 2);
    if (id === "antigravity")
        minutes = Math.max(minutes, minutesOr(cfg && cfg.antigravityMinutes, 15));
    return minutes * 60000;
}

function oldestReading(providers) {
    var oldest = 0;
    for (var i = 0; i < (providers || []).length; i++) {
        var at = Number(providers[i] && providers[i].at) || 0;
        if (at > 0 && (oldest === 0 || at < oldest))
            oldest = at;
    }
    return oldest;
}

function dueProviders(wanted, tried, nowMs, cfg) {
    var due = [];
    for (var i = 0; i < (wanted || []).length; i++) {
        var id = wanted[i];
        var since = nowMs - Number((tried || {})[id] || 0);
        if (!(since >= 0) || since >= providerTtl(id, cfg))
            due.push(id);
    }
    return due;
}

function markTried(tried, ids, nowMs) {
    var next = {};
    for (var key in tried || {})
        next[key] = tried[key];
    for (var i = 0; i < (ids || []).length; i++)
        next[ids[i]] = nowMs;
    return next;
}

function readStore(text) {
    try {
        var kept = JSON.parse(text);
        var list = Array.isArray(kept.providers) ? kept.providers : [];
        var providers = [];
        for (var i = 0; i < list.length; i++)
            if (list[i] && typeof list[i] === "object" && typeof list[i].id === "string")
                providers.push(list[i]);
        var tried = {};
        if (kept.tried && typeof kept.tried === "object") {
            for (var id in kept.tried)
                if (Number(kept.tried[id]) > 0)
                    tried[id] = Number(kept.tried[id]);
        } else if (Array.isArray(kept.asked)) {
            for (var k = 0; k < kept.asked.length; k++)
                if (typeof kept.asked[k] === "string")
                    tried[kept.asked[k]] = Number(kept.triedAt) || 0;
        }
        return {
            tried: tried,
            providers: providers,
            installed: cleanInstalled(kept.installed)
        };
    } catch (e) {
        return { tried: {}, providers: [], installed: null };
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

function cleanInstalled(list) {
    if (!Array.isArray(list))
        return null;
    var out = [];
    for (var i = 0; i < list.length; i++)
        if (PROVIDER_ORDER.indexOf(list[i]) >= 0 && out.indexOf(list[i]) < 0)
            out.push(list[i]);
    return out;
}

function parseInstalled(text) {
    try {
        return cleanInstalled(JSON.parse(String(text || "").trim()).installed);
    } catch (e) {
        return null;
    }
}

function knownProviders() {
    var out = [];
    for (var i = 0; i < PROVIDER_ORDER.length; i++)
        out.push({ id: PROVIDER_ORDER[i], name: PROVIDER_META[PROVIDER_ORDER[i]].name });
    return out;
}

function unionIds(first, second) {
    var all = (first || []).concat(second || []);
    var out = [];
    for (var i = 0; i < PROVIDER_ORDER.length; i++)
        if (all.indexOf(PROVIDER_ORDER[i]) >= 0)
            out.push(PROVIDER_ORDER[i]);
    return out;
}

function providerOn(values, id, installed, fallback) {
    var v = (values || {})["provider." + id];
    if (typeof v === "boolean")
        return v;
    return (installed || fallback || []).indexOf(id) >= 0;
}

function chosenProviders(values, installed, fallback) {
    var out = [];
    for (var i = 0; i < PROVIDER_ORDER.length; i++)
        if (providerOn(values, PROVIDER_ORDER[i], installed, fallback))
            out.push(PROVIDER_ORDER[i]);
    return out;
}

function windowKind(w) {
    var kind = w && w.kind;
    if (kind === "session" || kind === "daily" || kind === "weekly")
        return kind;
    var mins = Number(w && w.durationMins);
    if (mins > 0 && mins <= 1440)
        return "session";
    if (mins >= 10080)
        return "weekly";
    return "other";
}

function windowScope(w) {
    var label = String((w && w.label) || "");
    var at = label.indexOf(" · ");
    return at >= 0 ? label.slice(at + 3).trim() : "";
}

function windowKey(w) {
    var kind = windowKind(w);
    var scope = windowScope(w);
    if (scope)
        return kind + ":" + scope.toLowerCase();
    if (kind === "other")
        return "other:" + String((w && w.label) || "").toLowerCase();
    return kind;
}

var BASE_WINDOWS = [
    { key: "session", label: "5-hour" },
    { key: "daily", label: "Daily" },
    { key: "weekly", label: "Weekly" }
];

var DAILY_RESET_HOUR = 5;
var DAY_MS = 86400000;
var DAILY_PROVIDERS = {
    claude: true,
    antigravity: true
};

function nextDailyResetMs(nowMs, resetHour) {
    var d = new Date(nowMs);
    var hour = typeof resetHour === "number" ? resetHour : DAILY_RESET_HOUR;
    var reset = new Date(d.getFullYear(), d.getMonth(), d.getDate(), hour, 0, 0, 0);
    if (reset.getTime() <= nowMs)
        reset = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1, hour, 0, 0, 0);
    return reset.getTime();
}

function savedDays(unusedByToday, dailySlice) {
    return Math.round(Math.max(0, unusedByToday / dailySlice - 1) * 10000) / 10000;
}

var GOLD_LEVELS = 6;
var GOLD_DULL = {
    shine: { hue: 46, saturation: 0.3, lightness: 0.66 },
    body: { hue: 42, saturation: 0.34, lightness: 0.46 },
    dusk: { hue: 39, saturation: 0.35, lightness: 0.38 },
    shade: { hue: 36, saturation: 0.36, lightness: 0.27 },
    gleam: 0.12
};
var GOLD_PURE = {
    shine: { hue: 51, saturation: 1, lightness: 0.8 },
    body: { hue: 45, saturation: 0.96, lightness: 0.5 },
    dusk: { hue: 40, saturation: 0.95, lightness: 0.4 },
    shade: { hue: 34, saturation: 0.95, lightness: 0.27 },
    gleam: 0.9
};
var GOLD_LIGHT_THEME = 0.72;

function goldTone(level, light) {
    var step = Math.max(1, Math.min(GOLD_LEVELS, Math.ceil(level) || 1)) - 1;
    var left = 1 - step / (GOLD_LEVELS - 1);
    var t = 1 - left * left;
    var mix = function (from, to) {
        return from + (to - from) * t;
    };
    var tone = function (name) {
        var from = GOLD_DULL[name];
        var to = GOLD_PURE[name];
        return {
            hue: mix(from.hue, to.hue) / 360,
            saturation: mix(from.saturation, to.saturation),
            lightness: mix(from.lightness, to.lightness) * (light ? GOLD_LIGHT_THEME : 1)
        };
    };
    return {
        shine: tone("shine"),
        body: tone("body"),
        dusk: tone("dusk"),
        shade: tone("shade"),
        gleam: mix(GOLD_DULL.gleam, GOLD_PURE.gleam)
    };
}

function dailyWindowFromWeekly(weekly, nowMs, providerId) {
    if (!weekly || !weekly.resetsAt)
        return null;
    var used = Number(weekly.usedPercent);
    var weeklyResetMs = Date.parse(weekly.resetsAt);
    if (!isFinite(used) || !isFinite(weeklyResetMs) || !isFinite(nowMs))
        return null;
    var durationMins = Number(weekly.durationMins);
    var totalDays = durationMins > 0 ? Math.max(1, Math.round(durationMins / 1440)) : 7;
    var nextResetMs = nextDailyResetMs(nowMs, DAILY_RESET_HOUR);
    var futureDays = Math.max(0, Math.min(totalDays - 1, Math.round((weeklyResetMs - nextResetMs) / DAY_MS)));
    var dayNumber = totalDays - futureDays;
    var dailySlice = 100 / totalDays;
    var allowedByToday = dayNumber * dailySlice;
    var remainingInSlice = allowedByToday - used;
    var remainingFrac = Math.max(0, Math.min(1, remainingInSlice / dailySlice));
    var dailyUsed = Math.round((1 - remainingFrac) * 1000) / 10;
    var overuse = remainingInSlice < 0 ? Math.round((-remainingInSlice / dailySlice) * 10000) / 10000 : 0;
    return {
        id: (providerId || "claude") + "-daily",
        kind: "daily",
        label: "Daily",
        usedPercent: dailyUsed,
        overuse: overuse,
        surplus: savedDays(allowedByToday - used, dailySlice),
        resetsAt: new Date(nextResetMs).toISOString(),
        durationMins: 1440,
        artificial: true
    };
}

function withArtificialWindows(provider, nowMs) {
    var all = (provider.primary || []).concat(provider.extra || []);
    if (!DAILY_PROVIDERS[provider.id])
        return all;
    var hasDaily = false;
    var weeklyIdx = -1;
    for (var i = 0; i < all.length; i++) {
        var key = windowKey(all[i]);
        if (key === "daily")
            hasDaily = true;
        else if (key === "weekly" && weeklyIdx < 0)
            weeklyIdx = i;
    }
    if (hasDaily || weeklyIdx < 0)
        return all;
    var daily = dailyWindowFromWeekly(all[weeklyIdx], nowMs, provider.id);
    if (!daily)
        return all;
    var out = all.slice();
    out.splice(weeklyIdx, 0, daily);
    return out;
}

function windowChoices(readings) {
    var out = BASE_WINDOWS.map(function (b) { return { key: b.key, label: b.label }; });
    var seen = { session: true, daily: true, weekly: true };
    for (var i = 0; i < (readings || []).length; i++) {
        var p = readings[i] || {};
        var list = (p.primary || []).concat(p.extra || []);
        for (var j = 0; j < list.length; j++) {
            var key = windowKey(list[j]);
            if (seen[key])
                continue;
            seen[key] = true;
            out.push({ key: key, label: String(list[j].label || key) });
        }
    }
    return out;
}

function defaultWindowOn(size, key) {
    return key === "session" || key === "daily" || key === "weekly" || size === "large";
}

function windowOn(values, size, key) {
    var v = (values || {})["windows." + size + "." + key];
    return typeof v === "boolean" ? v : defaultWindowOn(size, key);
}

function shownProviders(readings, ids, values, size, nowMs) {
    var now = typeof nowMs === "number" && isFinite(nowMs) ? nowMs : Date.now();
    var out = [];
    var picked = pickReadings(readings, ids);
    for (var i = 0; i < picked.length; i++) {
        var p = picked[i];
        var all = withArtificialWindows(p, now);
        var windows = [];
        for (var j = 0; j < all.length; j++)
            if (windowOn(values, size, windowKey(all[j])))
                windows.push(all[j]);
        if (hasData(p) && windows.length === 0)
            continue;
        out.push({
            id: p.id,
            name: p.name || (PROVIDER_META[p.id] ? PROVIDER_META[p.id].name : p.id),
            error: hasData(p) ? "" : p.error || "",
            windows: windows
        });
    }
    return out;
}
