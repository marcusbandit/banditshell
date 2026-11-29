.pragma library

function before(trail, at) {
    for (let i = trail.length - 1; i >= 0; i--)
        if (trail[i].t <= at)
            return trail[i];
    return trail[0];
}

function side(a, b, p) {
    return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
}

function inside(p, a, b, c) {
    const s1 = side(a, b, p), s2 = side(b, c, p), s3 = side(c, a, p);
    return !((s1 < 0 || s2 < 0 || s3 < 0) && (s1 > 0 || s2 > 0 || s3 > 0));
}

function aiming(trail, now, box, left, opts) {
    const o = Object.assign({ window: 60, still: 50, speed: 0.12, slack: 8 }, opts || {});
    if (!trail || trail.length < 2 || !box)
        return false;
    const p = trail[trail.length - 1];
    if (now - p.t > o.still)
        return false;
    const q = before(trail, p.t - o.window);
    const dt = p.t - q.t;
    if (dt <= 0 || Math.hypot(p.x - q.x, p.y - q.y) / dt < o.speed)
        return false;
    const edge = left ? box.x + box.width : box.x;
    const top = { x: edge, y: box.y - o.slack };
    const bottom = { x: edge, y: box.y + box.height + o.slack };
    return inside(p, q, top, bottom) && p.x !== q.x;
}

function keep(trail, now, span) {
    return trail.filter(s => now - s.t <= span);
}
