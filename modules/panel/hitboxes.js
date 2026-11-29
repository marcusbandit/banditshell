.pragma library

const KINDS = ["press", "hover", "drag", "wheel"];

function mouseKinds(buttons, hovers, drags) {
    const kinds = [];
    if (buttons)
        kinds.push("press");
    if (hovers)
        kinds.push("hover");
    if (drags)
        kinds.push("drag");
    if (!buttons)
        kinds.push("wheel");
    return kinds;
}

function meet(a, b) {
    if (!a || !b)
        return null;
    const x = Math.max(a.x, b.x);
    const y = Math.max(a.y, b.y);
    const right = Math.min(a.x + a.width, b.x + b.width);
    const bottom = Math.min(a.y + a.height, b.y + b.height);
    return right > x && bottom > y ? { x, y, width: right - x, height: bottom - y } : null;
}

function grow(r, by) {
    return by > 0 ? { x: r.x - by, y: r.y - by, width: r.width + by * 2, height: r.height + by * 2 } : r;
}

function listOf(list) {
    const out = [];
    if (!list)
        return out;
    for (let i = 0; i < list.length; i++)
        out.push(list[i]);
    return out;
}

function ordered(kinds) {
    return KINDS.filter(k => kinds.indexOf(k) >= 0);
}

function walk(root, probe, size) {
    const found = Object.create(null);
    const keys = [];
    const zones = [];
    const add = (r, kinds) => {
        const box = { x: Math.round(r.x), y: Math.round(r.y), width: Math.round(r.width), height: Math.round(r.height) };
        if (box.width <= 0 || box.height <= 0)
            return;
        const key = `${box.x},${box.y},${box.width},${box.height}`;
        if (!found[key]) {
            found[key] = Object.assign(box, { kinds: [] });
            keys.push(key);
        }
        found[key].kinds = ordered(found[key].kinds.concat(kinds));
    };
    const visit = (item, clip) => {
        if (!item || item === probe.self || !item.visible || item.enabled === false)
            return;
        let area = clip;
        if (item.clip) {
            area = meet(clip, probe.rect(item));
            if (!area)
                return;
        }
        const own = probe.kinds(item);
        let rect = null;
        if (own.length) {
            rect = probe.rect(item);
            const r = meet(rect, area);
            if (r)
                add(r, own);
        }
        for (const handler of listOf(item.resources)) {
            if (!handler || handler.enabled === false)
                continue;
            const kinds = probe.kinds(handler);
            if (!kinds.length)
                continue;
            rect = rect || probe.rect(item);
            const r = meet(grow(rect, probe.margin(handler)), area);
            if (r)
                add(r, kinds);
        }
        const zone = probe.zone(item);
        if (zone && zone.length > 2)
            zones.push(zone.map(p => ({ x: Math.round(p.x), y: Math.round(p.y) })));
        for (const child of listOf(item.children))
            visit(child, area);
    };
    visit(root, { x: 0, y: 0, width: size.width, height: size.height });
    return { boxes: keys.map(k => found[k]), zones };
}

function within(r, x, y) {
    return !!r && x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height;
}

function apply(op, base, other) {
    switch (op) {
    case "subtract":
        return base && !other;
    case "intersect":
        return base && other;
    case "xor":
        return base !== other;
    default:
        return base || other;
    }
}

function shapeHas(node, x, y) {
    let base = within(node.rect, x, y);
    for (const child of node.regions || [])
        base = apply(child.op, base, shapeHas(child, x, y));
    return base;
}

function inside(region, x, y) {
    return !region || apply(region.op, false, shapeHas(region, x, y));
}

function edges(node, xs, ys) {
    if (node.rect && node.rect.width > 0 && node.rect.height > 0) {
        xs.push(node.rect.x, node.rect.x + node.rect.width);
        ys.push(node.rect.y, node.rect.y + node.rect.height);
    }
    for (const child of node.regions || [])
        edges(child, xs, ys);
}

function cuts(from, to, all) {
    const inner = all.filter(v => v > from && v < to);
    return [from, ...inner, to].sort((a, b) => a - b).filter((v, i, list) => i === 0 || v !== list[i - 1]);
}

function pieces(rect, region) {
    if (!region)
        return [rect];
    const xs = [], ys = [];
    edges(region, xs, ys);
    const cols = cuts(rect.x, rect.x + rect.width, xs);
    const rows = cuts(rect.y, rect.y + rect.height, ys);
    const out = [];
    let open = [];
    for (let j = 0; j + 1 < rows.length; j++) {
        const cy = (rows[j] + rows[j + 1]) / 2;
        const spans = [];
        for (let i = 0; i + 1 < cols.length; i++) {
            if (!inside(region, (cols[i] + cols[i + 1]) / 2, cy))
                continue;
            const last = spans[spans.length - 1];
            if (last && last.right === cols[i])
                last.right = cols[i + 1];
            else
                spans.push({ left: cols[i], right: cols[i + 1] });
        }
        const next = [];
        for (const s of spans) {
            const same = open.find(o => o.x === s.left && o.x + o.width === s.right && o.y + o.height === rows[j]);
            if (same) {
                same.height = rows[j + 1] - same.y;
                next.push(same);
            } else {
                const piece = { x: s.left, y: rows[j], width: s.right - s.left, height: rows[j + 1] - rows[j] };
                out.push(piece);
                next.push(piece);
            }
        }
        open = next;
    }
    return out;
}

function draw(found, region) {
    const out = [];
    for (const box of found.boxes)
        for (const piece of pieces(box, region))
            out.push(Object.assign({}, piece, { kinds: box.kinds }));
    return out;
}
