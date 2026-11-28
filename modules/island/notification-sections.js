const SECTIONS = [
    { key: "messages", title: "Messages" },
    { key: "apps", title: "Apps" },
    { key: "silent", title: "Silent" }
];

const LOW = 0;

const CHATS = /^(discord|vesktop|webcord|legcord|armcord|signal|telegram|whatsapp|zapzap|slack|element|fractal|nheko|teams|messenger|caprine|beeper|ferdium|session|wire|threema|dino|gajim|kdeconnect|chatterino)\b/i;

function sectionOf(entry) {
    if (!entry)
        return "apps";
    if (entry.urgency === LOW)
        return "silent";
    if (/^im(\.|$)/.test(String(entry.category || "")))
        return "messages";
    const names = [entry.appName, entry.desktopEntry, entry.appId].map(n => String(n || "").split(".").pop());
    return names.some(n => CHATS.test(n)) ? "messages" : "apps";
}

function chats(groups) {
    const out = [];
    for (const group of groups || []) {
        const entries = group.entries || [];
        if (!entries.some(e => e.relayed)) {
            out.push(group);
            continue;
        }
        const open = {};
        for (const entry of entries) {
            const chat = String(entry.summary || "").split(" \u2022 ")[0].trim();
            const key = `chat:${group.key}:${chat}`;
            if (!open[key]) {
                open[key] = { key: key, chat: chat, relay: true, fresh: false, entries: [] };
                out.push(open[key]);
            }
            open[key].entries.push(entry);
            if (entry.fresh && !entry.leaving)
                open[key].fresh = true;
        }
    }
    return out;
}

function split(groups, extraSilent) {
    const filled = { messages: [], apps: [], silent: [] };
    for (const group of chats(groups)) {
        const head = (group.entries || []).find(e => !e.leaving) || group.entries[0];
        filled[sectionOf(head)].push(group);
    }
    return SECTIONS.filter(s => filled[s.key].length > 0 || (s.key === "silent" && extraSilent > 0)).map(s => ({ key: s.key, title: s.title, groups: filled[s.key].filter(g => !g.relay), fresh: filled[s.key].filter(g => g.relay && g.fresh), relayed: filled[s.key].filter(g => g.relay && !g.fresh) }));
}

function newest(groups) {
    let best = null;
    for (const group of groups || [])
        for (const entry of group.entries || [])
            if (!entry.leaving && (!best || (entry.time || 0) > (best.time || 0)))
                best = entry;
    return best;
}

function seen(top, height, viewTop, viewBottom) {
    if (height <= 0)
        return 1;
    return Math.max(0, Math.min(1, (viewBottom - top) / height));
}
