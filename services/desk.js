.pragma library

function overlap(a, b) {
    return Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
}

function columns(items) {
    const out = [];
    const keys = Object.keys(items).sort((a, b) => items[a].x - items[b].x || items[a].y - items[b].y);
    for (const key of keys) {
        const mine = items[key];
        const home = out.find(column => column.every(k => overlap(items[k], mine) > Math.min(items[k].width, mine.width) / 2));
        if (home)
            home.push(key);
        else
            out.push([key]);
    }
    for (const column of out)
        column.sort((a, b) => items[a].y - items[b].y);
    return out;
}

function order(items) {
    return columns(items).reduce((all, column) => all.concat(column), []);
}

function moveInto(items, key, target, gap) {
    const mine = items[key];
    const goal = items[target];
    if (!mine || !goal || key === target)
        return {};
    const column = columns(items).find(c => c.includes(target));
    const inside = column.includes(key);
    const from = column.indexOf(key);
    const to = column.indexOf(target);
    const gaps = column.map((k, i) => i ? items[k].y - items[column[i - 1]].y - items[column[i - 1]].height : 0);
    const line = column.filter(k => k !== key);
    line.splice(to, 0, key);
    const start = items[column[0]].y;
    const out = {};
    let y = start;
    line.forEach((k, i) => {
        const before = !i ? 0 : inside ? gaps[i] : k === key || line[i - 1] === key ? gap : gaps[column.indexOf(k)];
        y += before;
        if (Math.abs(items[k].y - y) > 0.5 || k === key)
            out[k] = { x: k === key && !inside ? besides(mine, goal, items) : items[k].x, y };
        y += items[k].height;
    });
    if (inside && from === to)
        return {};
    return out;
}

function besides(mine, goal, items) {
    const middle = Object.keys(items).reduce((most, k) => Math.max(most, items[k].x + items[k].width), 0) / 2;
    return goal.x + goal.width / 2 > middle ? goal.x + goal.width - mine.width : goal.x;
}

function standIn(keys, sizes, screen, gap) {
    const left = { x: gap, y: gap };
    const right = { x: screen.width - gap, y: gap };
    const out = {};
    for (const key of keys) {
        const size = sizes[key];
        const at = size.side === "left" ? left : right;
        out[key] = { x: size.side === "left" ? at.x : at.x - size.width, y: at.y, width: size.width, height: size.height };
        at.y += size.height + gap;
    }
    return out;
}

function fitted(items, screen) {
    const out = {};
    for (const key of Object.keys(items)) {
        const r = items[key];
        out[key] = { x: r.x / screen.width, y: r.y / screen.height, width: r.width / screen.width, height: r.height / screen.height };
    }
    return out;
}
