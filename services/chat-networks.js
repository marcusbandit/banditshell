const NETWORKS = {
    discordgo: { cls: "discord", name: "Discord" },
    discord: { cls: "discord", name: "Discord" },
    signal: { cls: "signal", name: "Signal" },
    telegram: { cls: "telegram", name: "Telegram" },
    whatsapp: { cls: "whatsapp", name: "WhatsApp" },
    facebookgo: { cls: "messenger", name: "Messenger" },
    instagramgo: { cls: "instagram", name: "Instagram" },
    gmessages: { cls: "google-messages", name: "Google Messages" },
    slackgo: { cls: "slack", name: "Slack" },
    linkedin: { cls: "linkedin", name: "LinkedIn" },
    twitter: { cls: "x", name: "X" },
    imessage: { cls: "imessage", name: "iMessage" }
};

const BEFORE = 120000;
const AFTER = 5000;

function networkOf(account) {
    const key = String(account || "").split(".")[0].toLowerCase();
    return NETWORKS[key] || null;
}

function relayed(entry) {
    return [entry && entry.appName, entry && entry.desktopEntry, entry && entry.appIcon].some(n => /beeper/i.test(String(n || "")));
}

function chatOf(summary) {
    return String(summary || "").split(" • ")[0].trim();
}

function pick(rows, entry) {
    const time = Number(entry && entry.time) || 0;
    const chat = chatOf(entry && entry.summary);
    let best = null;
    let bestScore = Infinity;
    for (const row of rows || []) {
        const gap = time - Number(row.time || 0);
        if (gap > BEFORE || gap < -AFTER)
            continue;
        const score = Math.abs(gap) - (chat && row.title === chat ? BEFORE * 2 : 0);
        if (score < bestScore) {
            best = row;
            bestScore = score;
        }
    }
    return best;
}

function windowOf(entries) {
    const times = (entries || []).map(e => Number(e.time) || 0).filter(t => t > 0);
    if (times.length === 0)
        return null;
    return { since: Math.min(...times) - BEFORE, until: Math.max(...times) + AFTER };
}
