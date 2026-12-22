.pragma library

const KEYS = ["widgetClock", "widgetWeather", "widgetMedia", "widgetSystem", "widgetLimits", "widgetReminders", "widgetBuildQueue", "widgetActionRuns"];

const DESK = {
    widgetClock: "clock", widgetWeather: "weather", widgetMedia: "media", widgetSystem: "system",
    widgetLimits: "limits", widgetBuildQueue: "builds", widgetActionRuns: "actions", widgetReminders: "reminders"
};

const SIZES = {
    clock: { width: 330, height: 330, side: "right" },
    weather: { width: 330, height: 100, side: "right" },
    media: { width: 330, height: 190, side: "right" },
    reminders: { width: 330, height: 190, side: "right" },
    system: { width: 330, height: 160, side: "left" },
    limits: { width: 330, height: 190, side: "left" },
    builds: { width: 330, height: 160, side: "left" },
    actions: { width: 330, height: 160, side: "left" }
};

function ordered(keys, before, desk) {
    const at = key => desk.indexOf(DESK[key]);
    const shown = keys.filter(k => at(k) >= 0).sort((a, b) => at(a) - at(b));
    const rest = keys.filter(k => at(k) < 0).sort((a, b) => before.indexOf(a) - before.indexOf(b));
    return shown.concat(rest);
}

function sameSet(a, b) {
    return a.length === b.length && a.every(k => b.includes(k));
}

function picture(desk, on, aspect, standIn, fitted) {
    const screen = desk ? { width: desk.width, height: desk.height } : { width: 1440 * aspect, height: 1440 };
    const gap = desk ? desk.gap : 24;
    const items = {};
    const names = on.map(k => DESK[k]);
    if (desk)
        for (const name of names)
            if (desk.items[name])
                items[name] = desk.items[name];
    const waiting = names.filter(name => !items[name]);
    const placed = standIn(waiting, SIZES, screen, gap);
    for (const name of waiting) {
        const at = placed[name];
        const above = Object.keys(items).filter(k => waiting.indexOf(k) < 0).map(k => items[k]).filter(r => r.x < at.x + at.width && at.x < r.x + r.width);
        const down = above.reduce((most, r) => Math.max(most, r.y + r.height), 0);
        items[name] = { x: at.x, y: at.y + down, width: at.width, height: at.height };
    }
    return { spots: fitted(items, screen), waiting: desk ? waiting : [] };
}
