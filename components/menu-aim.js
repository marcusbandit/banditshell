.pragma library

function reach(t, bend) {
    return Math.pow(Math.max(0, Math.min(1, t)), bend);
}

function within(p, q, edge, top, bottom, bend) {
    const run = edge - q.x;
    const dx = p.x - q.x;
    if (run === 0 || dx * Math.sign(run) <= 0)
        return false;
    const t = dx / run;
    if (t > 1)
        return false;
    const high = q.y + (top - q.y) * reach(t, bend);
    const low = q.y + (bottom - q.y) * reach(t, bend);
    return p.y >= Math.min(high, low) && p.y <= Math.max(high, low);
}

function outline(q, box, left, opts) {
    const o = Object.assign({ slack: 8, bend: 0.4, steps: 16 }, opts || {});
    const edge = left ? box.x + box.width : box.x;
    const top = box.y - o.slack, bottom = box.y + box.height + o.slack;
    const upper = [], lower = [];
    for (let i = 0; i <= o.steps; i++) {
        const t = i / o.steps;
        const x = q.x + (edge - q.x) * t;
        upper.push({ x, y: q.y + (top - q.y) * reach(t, o.bend) });
        lower.push({ x, y: q.y + (bottom - q.y) * reach(t, o.bend) });
    }
    return [...upper, ...lower.reverse()];
}

function inZone(p, anchor, box, left, opts) {
    const o = Object.assign({ slack: 8, bend: 0.4 }, opts || {});
    if (!p || !anchor || !box)
        return false;
    const edge = left ? box.x + box.width : box.x;
    return within(p, anchor, edge, box.y - o.slack, box.y + box.height + o.slack, o.bend);
}
