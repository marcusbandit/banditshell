.pragma library

const TABS = [{ named: "Computer" }, { named: "Online" }, { named: "System" }, { named: "Developer" }].map(tab => tab.named);

const KINDS = {
    contents: { name: "Text in files", icon: "find_in_page", query: "lemon", result: "Lemon cake.md", detail: "2 lemons" },
    shellRecent: { name: "Recent files", icon: "history", query: "budget", result: "Budget.ods", detail: "Opened today" },
    clipboardInSearch: { name: "Clipboard", icon: "content_paste_search", query: "example", result: "you@example.com", detail: "Copied" },
    notificationsInSearch: { name: "Notifications", icon: "notifications", query: "parcel", result: "New parcel", detail: "Post" },
    shellKeys: { name: "Keybinds", icon: "keyboard", query: "close", result: "Close window", detail: "Super Q" },
    shellActions: { name: "Shell actions", icon: "bolt", query: "restart", result: "Restart shell", detail: "Action" },
    shellTray: { name: "Tray apps", icon: "inventory_2", query: "sync", result: "Sync client", detail: "Tray" },
    shellWorkspaces: { name: "Workspaces", icon: "layers", query: "special", result: "Scratchpad", detail: "Workspace" },
    onlineTranslate: { name: "Translation", icon: "translate", query: "translate good morning", result: "God morgen", detail: "Danish" },
    onlineWeather: { name: "Weather", icon: "partly_cloudy_day", query: "weather oslo", result: "7\u00b0, light rain", detail: "Oslo" },
    onlineDefine: { name: "Dictionary", icon: "menu_book", query: "define lantern", result: "Portable light", detail: "Lantern" },
    onlinePackages: { name: "Packages", icon: "package_2", query: "install gimp", result: "Install gimp", detail: "Package" },
    onlineGithub: { name: "GitHub", icon: "book", query: "gh notes", result: "alex/notes", detail: "Repository" },
    onlineBrowser: { name: "Bookmarks", icon: "bookmark", query: "recipes", result: "Sunday recipes", detail: "Bookmark" },
    onlineSpeedtest: { name: "Speed test", icon: "speed", query: "speed test", result: "480 Mbit/s", detail: "Speed" },
    onlineVideos: { name: "Videos", icon: "movie", query: "download video", result: "Save video", detail: "Link" },
    systemBrightness: { name: "Brightness", icon: "brightness_medium", query: "brightness 60", result: "Set to 60%", detail: "Screen" },
    systemWifi: { name: "Wi-Fi", icon: "wifi", query: "wifi", result: "Join Guest", detail: "Wi-Fi" },
    systemVpn: { name: "VPN", icon: "vpn_lock", query: "vpn", result: "Connect Office", detail: "VPN" },
    systemRecording: { name: "Recording", icon: "screen_record", query: "record", result: "Record screen", detail: "Video" },
    devOpsSsh: { name: "SSH hosts", icon: "dns", query: "ssh web", result: "Open web-1", detail: "SSH" },
    devOpsPorts: { name: "Ports", icon: "lan", query: "port 8080", result: "8080, node", detail: "Listening" },
    devOpsServices: { name: "Services", icon: "settings_suggest", query: "service nginx", result: "Restart nginx", detail: "Running" },
    devOpsContainers: { name: "Containers", icon: "deployed_code", query: "container db", result: "Logs of db", detail: "Up 2 days" },
    devOpsPhone: { name: "Phone", icon: "mobile", query: "phone ring", result: "Ring my phone", detail: "84%" }
};

const FALLBACKS = {
    fallbackWeb: { name: "Web", icon: "travel_explore" },
    fallbackYoutube: { name: "YouTube", icon: "smart_display" },
    fallbackWikipedia: { name: "Wikipedia", icon: "menu_book" },
    fallbackMaps: { name: "Map", icon: "map" },
    fallbackTerminal: { name: "Terminal", icon: "terminal" }
};

const UNKNOWN = "blue kettle";

const SCENES = {
    open: ["concept", "searchAt", "launcherW", "launcherIcon", "alphabetW", "alphabetIcon", "alphabetFavourites", "listPinned", "listRecents"],
    nothing: Object.keys(FALLBACKS).concat("webSearch"),
    clipboard: ["clip", "clipDays", "clipEnter", "clipIgnore", "clipMax", "clipText", "clipBlob"],
    ask: ["aiOn", "aiBackend", "aiModel", "aiWeb", "aiKey", "aiAddress", "aiOllama"]
};

const LIVE_WORDS = { shellKeys: "close", shellActions: "restart", shellTray: "tray", shellWorkspaces: "special" };

const HAND = "\u270b";
const TONES = { none: "", light: "\ud83c\udffb", "medium-light": "\ud83c\udffc", medium: "\ud83c\udffd", "medium-dark": "\ud83c\udffe", dark: "\ud83c\udfff" };
const SCRAMBLE = "Abcd-1234-Efgh-5678-Ijkl-9012-Mnop-3456-Qrst-7890-Uvwx-1234-Yzab";

const hour = v => `${v < 10 ? "0" : ""}${v}:00`;
const last = path => String(path || "").split(",")[0].trim();

const ANSWERS = {
    hiddenFiles: v => v === "off" ? null : { query: "config", icon: "visibility", result: v === "all" ? ".profile" : ".config/app.toml", detail: "Hidden file" },
    ignoredFiles: v => v ? null : { query: "build", icon: "draft", result: "build/output.log", detail: "Ignored file" },
    onlineTranslateTo: (v, shown) => ({ query: "translate good morning", icon: "translate", result: "Good morning", detail: shown }),
    systemLowestBrightness: v => ({ query: "brightness 0", icon: "brightness_low", result: `Brightness to ${v}%`, detail: "Screen" }),
    systemRecordingFolder: v => ({ query: "record", icon: "screen_record", result: "Record the screen", detail: last(v) || "~/Videos" }),
    projectFolders: v => ({ query: "project site", icon: "folder_code", result: "site", detail: last(v) }),
    projectDepth: v => ({ query: "project site", icon: "folder_code", result: ["work", "2026", "client", "site"].slice(4 - v).join("/"), detail: "Project" }),
    projectSkip: v => ({ query: "project site", icon: "folder_off", result: "site", detail: v ? `Not in ${last(v)}` : "Project" }),
    scriptsFolder: v => ({ query: "backup", icon: "terminal", result: "backup.sh", detail: last(v) || "Script" }),
    currency: v => ({ query: "100 usd", icon: "currency_exchange", result: `100 USD in ${v}`, detail: "Rates" }),
    skinTone: v => ({ query: "raised hand", icon: "front_hand", result: `${HAND}${TONES[v] || ""} Raised hand`, detail: "Emoji" }),
    passwordLength: v => ({ query: "password", icon: "password", result: SCRAMBLE.slice(0, v), detail: `${v}` }),
    reminderHour: v => ({ query: "remind me tomorrow", icon: "notifications_active", result: "Tomorrow", detail: hour(v) }),
    noteFolders: v => ({ query: "note plan", icon: "description", result: "Plan.md", detail: last(v) }),
    noteSkip: v => ({ query: "note plan", icon: "description", result: "Plan.md", detail: v ? `Not in ${last(v)}` : "Note" }),
    noteVault: (v, shown) => ({ query: "new note plan", icon: "note_add", result: "New note, plan", detail: shown }),
    quickNoteFolder: v => ({ query: "jot buy milk", icon: "edit_note", result: "Buy milk", detail: last(v) || "Quick note" }),
    focusMinutes: v => ({ query: "focus", icon: "timer", result: `Focus for ${v} min`, detail: "Timer" }),
    breakMinutes: v => ({ query: "focus break", icon: "coffee", result: `Break for ${v} min`, detail: "Timer" }),
    longBreakMinutes: v => ({ query: "focus break", icon: "self_improvement", result: `Long break for ${v} min`, detail: "Timer" }),
    roundsBeforeLongBreak: v => ({ query: "focus", icon: "timer", result: `Round 1 of ${v}`, detail: "Timer" }),
    pluginRank: v => ({ query: "hello", icon: "extension", result: "Hello, Alex", detail: "Plugin", last: v === "last", second: v === "mixed" })
};

function sceneOf(key) {
    if (KINDS[key] || ANSWERS[key])
        return "results";
    return Object.keys(SCENES).find(name => SCENES[name].indexOf(key) >= 0) || "";
}

function kindsIn(rows) {
    return rows.filter(row => !!KINDS[row.k]);
}

function rest(rows) {
    return rows.filter(row => !KINDS[row.k] && !FALLBACKS[row.k]);
}

function results(kinds, isOn, recent, value, shown) {
    const kindOf = k => Object.assign({ key: k }, KINDS[k]);
    const on = kinds.filter(k => k !== recent && isOn(k)).map(kindOf);
    if (KINDS[recent])
        return { query: KINDS[recent].query, rows: (isOn(recent) ? [kindOf(recent)] : []).concat(on) };
    const answer = ANSWERS[recent] ? ANSWERS[recent](value, shown) : null;
    if (ANSWERS[recent]) {
        const at = !answer ? 0 : answer.last ? on.length : answer.second ? 1 : 0;
        const said = answer ? [Object.assign({ key: recent }, answer)] : [];
        return { query: answer ? answer.query : "config", rows: on.slice(0, at).concat(said, on.slice(at)) };
    }
    return { query: on.length ? on[0].query : "", rows: on };
}

function openTab(open, place, current) {
    const tabs = TABS.filter(tab => !!open[`${place}/${tab}`]);
    return tabs.find(tab => tab !== current) || tabs[0] || current;
}

function liveWords(key) {
    return FALLBACKS[key] ? UNKNOWN : LIVE_WORDS[key] || "";
}

function apps(text) {
    const seen = [];
    for (const part of String(text || "").split(",")) {
        const name = part.trim();
        if (name && seen.indexOf(name) < 0)
            seen.push(name);
    }
    return seen;
}
