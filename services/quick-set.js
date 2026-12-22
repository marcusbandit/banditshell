.pragma library

const GROUPS = {
    tiles: ["network", "bluetooth", "sound", "power"],
    switches: ["quiet", "awake", "microphone", "dark", "record", "vpn"],
    levels: ["volume", "brightness", "nightlight"]
};

const KEYS = GROUPS.tiles.concat(GROUPS.switches, GROUPS.levels);

function groupOf(key) {
    return Object.keys(GROUPS).find(g => GROUPS[g].includes(key)) || "";
}

function known(list) {
    const from = list && typeof list.length === "number" && typeof list !== "string" ? Array.from(list) : [];
    return from.filter((key, i) => KEYS.includes(key) && from.indexOf(key) === i);
}

function full(order) {
    const out = known(order);
    KEYS.forEach((key, i) => {
        if (out.includes(key))
            return;
        const before = KEYS.slice(0, i).reverse().find(k => out.includes(k) && groupOf(k) === groupOf(key));
        const after = KEYS.slice(i + 1).find(k => out.includes(k) && groupOf(k) === groupOf(key));
        const at = before ? out.indexOf(before) + 1 : after ? out.indexOf(after) : out.length;
        out.splice(at, 0, key);
    });
    return out;
}

function each(make) {
    return { tiles: make("tiles"), switches: make("switches"), levels: make("levels") };
}

function split(keys) {
    return each(group => keys.filter(key => GROUPS[group].includes(key)));
}

function present(order, missing) {
    const gone = known(missing);
    return full(order).filter(key => !gone.includes(key));
}

function shown(order, hidden, missing) {
    const here = present(order, missing);
    const off = known(hidden);
    const left = here.filter(key => !off.includes(key));
    return split(left.length ? left : here);
}

function hiddenIn(order, hidden, missing) {
    const off = known(hidden);
    return split(present(order, missing).filter(key => off.includes(key)));
}

function flip(hidden, key) {
    const off = known(hidden);
    return KEYS.filter(k => k === key ? !off.includes(k) : off.includes(k));
}

function lastOne(order, hidden, missing, key) {
    const off = known(hidden);
    const left = present(order, missing).filter(k => !off.includes(k));
    return left.length === 1 && left[0] === key;
}

function moved(order, seen, key, to) {
    const from = seen.indexOf(key);
    const at = Math.max(0, Math.min(seen.length - 1, to));
    const all = full(order);
    if (from < 0 || from === at)
        return all;
    const next = seen.slice();
    next.splice(at, 0, next.splice(from, 1)[0]);
    let i = 0;
    return all.map(k => seen.includes(k) ? next[i++] : k);
}

function slots(list, columns, width, height, gapX, gapY) {
    const cell = (width - gapX * (columns - 1)) / columns;
    const out = {};
    list.forEach((key, i) => {
        const column = i % columns;
        out[key] = {
            x: column * (cell + gapX),
            y: Math.floor(i / columns) * (height + gapY),
            width: i === list.length - 1 ? width - column * (cell + gapX) : cell
        };
    });
    return out;
}

function tall(count, columns, height, gapY) {
    const rows = Math.ceil(count / columns);
    return rows ? rows * height + (rows - 1) * gapY : 0;
}

function stack(heights, gap) {
    let y = 0;
    const tops = heights.map(h => {
        const top = y;
        y += h > 0 ? h + gap : 0;
        return top;
    });
    return { tops, total: Math.max(0, y - gap) };
}

function near(list, places, height, x, y) {
    let best = 0;
    let least = Infinity;
    list.forEach((key, i) => {
        const p = places[key];
        const far = Math.hypot(p.x + p.width / 2 - x, p.y + height / 2 - y);
        if (far < least) {
            least = far;
            best = i;
        }
    });
    return best;
}

function arrange(items, order, hidden) {
    const off = known(hidden);
    const name = item => item.control || item.key;
    const left = items.filter(item => !off.includes(name(item)));
    const all = full(order);
    const mine = left.filter(item => all.includes(name(item))).sort((a, b) => all.indexOf(name(a)) - all.indexOf(name(b)));
    if (mine.every((item, i) => i === 0 || KEYS.indexOf(name(mine[i - 1])) < KEYS.indexOf(name(item))))
        return left;
    return left.map(item => all.includes(name(item)) ? mine.shift() : item);
}

function read(list) {
    return known(list).join(" ");
}

function write(text) {
    return known(String(text || "").split(/\s+/));
}
