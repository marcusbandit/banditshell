.pragma library

const SIZES = ["small", "strip", "medium", "large"];

const COLUMNS = {
    left: ["system", "limits", "builds", "actions"],
    right: ["clock", "weather", "media", "reminders"]
};

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value));
}

function isPlace(place) {
    return !!place && (place.side === "left" || place.side === "right") && (place.edge === "top" || place.edge === "bottom") && typeof place.x === "number" && isFinite(place.x) && typeof place.y === "number" && isFinite(place.y);
}

function topLeft(place, width, height, area) {
    const x = place.side === "right" ? area.x + area.width - place.x - width : area.x + place.x;
    const y = place.edge === "bottom" ? area.y + area.height - place.y - height : area.y + place.y;
    return {
        x: clamp(x, area.x, Math.max(area.x, area.x + area.width - width)),
        y: clamp(y, area.y, Math.max(area.y, area.y + area.height - height))
    };
}

function placeAt(x, y, width, height, area, anchor) {
    const left = clamp(x, area.x, Math.max(area.x, area.x + area.width - width));
    const top = clamp(y, area.y, Math.max(area.y, area.y + area.height - height));
    const side = anchor ? anchor.side : left + width / 2 > area.x + area.width / 2 ? "right" : "left";
    const edge = anchor ? anchor.edge : top + height / 2 > area.y + area.height / 2 ? "bottom" : "top";
    return {
        side,
        edge,
        x: Math.round(side === "right" ? area.x + area.width - left - width : left - area.x),
        y: Math.round(edge === "bottom" ? area.y + area.height - top - height : top - area.y)
    };
}

function roomOf(place, rect, area, others, gap) {
    const across = o => o.x < rect.x + rect.width && o.x + o.width > rect.x;
    if (place.edge === "bottom") {
        let ceiling = area.y;
        for (const o of others)
            if (across(o) && o.y + o.height <= rect.y + 1)
                ceiling = Math.max(ceiling, o.y + o.height + gap);
        return Math.max(0, rect.y + rect.height - ceiling);
    }
    let floor = area.y + area.height;
    for (const o of others)
        if (across(o) && o.y >= rect.y + rect.height - 1)
            floor = Math.min(floor, o.y - gap);
    return Math.max(0, floor - rect.y);
}

function gapAround(rect, others, g) {
    const across = o => o.x < rect.x + rect.width && o.x + o.width > rect.x;
    let ceiling = g.y;
    let floor = g.y + g.height;
    for (const o of others) {
        if (!across(o))
            continue;
        if (o.y + o.height <= rect.y + 1)
            ceiling = Math.max(ceiling, o.y + o.height + g.gap);
        else if (o.y >= rect.y + rect.height - 1)
            floor = Math.min(floor, o.y - g.gap);
    }
    const top = Math.ceil((ceiling - g.y) / g.py - 1e-6);
    const bottom = Math.floor((floor - g.y + g.gap) / g.py + 1e-6);
    return { y: g.y + top * g.py, height: Math.max(0, (bottom - top) * g.py - g.gap) };
}

function filled(rect, others, g, least) {
    const gap = gapAround(rect, others, g);
    if (gap.height >= least)
        return { x: rect.x, y: gap.y, width: rect.width, height: gap.height };
    return { x: rect.x, y: gap.y, width: rect.width, height: span(least, g.py, g.gap) };
}

function columnOf(key) {
    return COLUMNS.left.includes(key) ? "left" : "right";
}

function stacked(key, heights, gap) {
    const side = columnOf(key);
    let y = 0;
    for (const other of COLUMNS[side]) {
        if (other === key)
            break;
        if (heights[other] > 0)
            y += heights[other] + gap;
    }
    return { side, edge: "top", x: 0, y };
}

function validSize(size, fallback, forms) {
    return (forms || SIZES).includes(size) ? size : fallback;
}

function situationOf(situations, situation) {
    return (situations || []).find(s => s && s.key === situation) || null;
}

function sizeKey(key, situations, situation) {
    const now = situationOf(situations, situation);
    return now ? `${key}@${now.key}` : key;
}

function restOf(sizes, key, situations, situation, base, forms) {
    const plain = validSize(sizes[key], base, forms);
    const now = situationOf(situations, situation);
    if (!now)
        return plain;
    const picked = sizes[`${key}@${now.key}`];
    if (picked === "hidden" && now.hides)
        return "hidden";
    if ((forms || SIZES).includes(picked))
        return picked;
    if (now.fallback === "hidden" && now.hides)
        return "hidden";
    return validSize(now.fallback, plain, forms);
}

function choicesOf(situation, forms) {
    const sizes = (forms || SIZES).slice();
    return situation && situation.hides ? sizes.concat(["hidden"]) : sizes;
}

function cellSpan(count, pitch, gap) {
    return Math.max(1, Math.round(count)) * pitch - gap;
}

function badgeSide(place) {
    return place && place.side === "right" ? "left" : "right";
}

function grid(area, pitch, gap) {
    const cols = Math.max(1, Math.round((area.width + gap) / pitch));
    const rows = Math.max(1, Math.round((area.height + gap) / pitch));
    return {
        x: area.x,
        y: area.y,
        width: area.width,
        height: area.height,
        gap,
        px: (area.width + gap) / cols,
        py: (area.height + gap) / rows
    };
}

function span(length, pitch, gap) {
    if (!(length > 0) || !(pitch > 0))
        return 0;
    return Math.max(1, Math.ceil((length + gap) / pitch - 1e-6)) * pitch - gap;
}

function boxOf(width, height, g) {
    return { width: span(width, g.px, g.gap), height: span(height, g.py, g.gap) };
}

function snapPlace(place, g) {
    return {
        side: place.side,
        edge: place.edge,
        x: Math.max(0, Math.round(place.x / g.px) * g.px),
        y: Math.max(0, Math.round(place.y / g.py) * g.py)
    };
}

function crowds(a, b, gap) {
    const slack = gap - 0.5;
    return a.x < b.x + b.width + slack && b.x < a.x + a.width + slack && a.y < b.y + b.height + slack && b.y < a.y + a.height + slack;
}

function freeSpot(x, y, width, height, others, g) {
    const lastCol = Math.max(0, Math.floor((g.width - width) / g.px + 1e-6));
    const lastRow = Math.max(0, Math.floor((g.height - height) / g.py + 1e-6));
    const wantCol = clamp(Math.round((x - g.x) / g.px), 0, lastCol);
    const wantRow = clamp(Math.round((y - g.y) / g.py), 0, lastRow);
    let best = null;
    let bestDistance = Infinity;
    for (let col = 0; col <= lastCol; col++) {
        const dx = (col - wantCol) * g.px;
        if (dx * dx >= bestDistance)
            continue;
        for (let row = 0; row <= lastRow; row++) {
            const dy = (row - wantRow) * g.py;
            const distance = dx * dx + dy * dy;
            if (distance >= bestDistance)
                continue;
            const spot = { x: g.x + col * g.px, y: g.y + row * g.py, width, height };
            if (others.some(o => crowds(spot, o, g.gap)))
                continue;
            best = spot;
            bestDistance = distance;
        }
    }
    const fallback = { x: g.x + wantCol * g.px, y: g.y + wantRow * g.py };
    return best ? { x: best.x, y: best.y } : fallback;
}

function cellsOf(box, g) {
    return `${Math.round((box.width + g.gap) / g.px)}x${Math.round((box.height + g.gap) / g.py)}`;
}

function reclaim(claims, before, now, displaced) {
    const changed = Object.keys(now).filter(key => now[key] !== before[key] && !displaced.includes(key));
    return changed.concat(claims.filter(key => !changed.includes(key)));
}

function ranked(keys, claims) {
    const first = claims.filter(key => keys.includes(key));
    return first.concat(keys.filter(key => !first.includes(key)));
}

function pushed(order, homes, g) {
    const taken = [];
    const away = {};
    for (const key of order) {
        const home = homes[key];
        if (!home)
            continue;
        const spot = taken.some(o => crowds(home, o, g.gap)) ? freeSpot(home.x, home.y, home.width, home.height, taken, g) : { x: home.x, y: home.y };
        taken.push({ x: spot.x, y: spot.y, width: home.width, height: home.height });
        if (Math.abs(spot.x - home.x) > 0.5 || Math.abs(spot.y - home.y) > 0.5)
            away[key] = spot;
    }
    return away;
}

function uncovered(rect, cover) {
    const x1 = Math.max(rect.x, cover.x);
    const y1 = Math.max(rect.y, cover.y);
    const x2 = Math.min(rect.x + rect.width, cover.x + cover.width);
    const y2 = Math.min(rect.y + rect.height, cover.y + cover.height);
    if (x1 >= x2 || y1 >= y2)
        return [rect];
    const bottom = rect.y + rect.height;
    const right = rect.x + rect.width;
    const left = [];
    if (rect.y < y1)
        left.push({ x: rect.x, y: rect.y, width: rect.width, height: y1 - rect.y });
    if (y2 < bottom)
        left.push({ x: rect.x, y: y2, width: rect.width, height: bottom - y2 });
    if (rect.x < x1)
        left.push({ x: rect.x, y: y1, width: x1 - rect.x, height: y2 - y1 });
    if (x2 < right)
        left.push({ x: x2, y: y1, width: right - x2, height: y2 - y1 });
    return left;
}

function hiddenBy(rect, covers) {
    if (!rect || !(rect.width > 0) || !(rect.height > 0) || !Array.isArray(covers))
        return false;
    let left = [rect];
    for (const cover of covers) {
        left = left.reduce((rest, r) => rest.concat(uncovered(r, cover)), []);
        if (!left.length)
            return true;
    }
    return false;
}

function aside(rects, cover, area, gap) {
    const still = rects.map(() => 0);
    if (!cover || !(cover.width > 0))
        return still;
    const moving = rects.map(r => !!r && crowds(r, cover, gap));
    if (!moving.includes(true))
        return still;
    const leftward = cover.x + cover.width / 2 >= area.x + area.width / 2;
    let by = 0;
    let grown = true;
    while (grown) {
        const group = rects.filter((r, i) => moving[i]);
        const low = Math.min(...group.map(r => r.x));
        const high = Math.max(...group.map(r => r.x + r.width));
        by = leftward ? Math.max(cover.x - gap - high, Math.min(0, area.x - low)) : Math.min(cover.x + cover.width + gap - low, Math.max(0, area.x + area.width - high));
        const landed = group.map(r => ({ x: r.x + by, y: r.y, width: r.width, height: r.height }));
        grown = false;
        rects.forEach((r, i) => {
            if (r && !moving[i] && landed.some(l => crowds(r, l, gap))) {
                moving[i] = true;
                grown = true;
            }
        });
    }
    return rects.map((r, i) => moving[i] ? by : 0);
}

function overlapArea(a, b) {
    const w = Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
    const h = Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
    return w > 0 && h > 0 ? w * h : 0;
}

function openFrom(rest, side, edge, width, height, area) {
    const x = side === "right" ? rest.x + rest.width - width : rest.x;
    const y = edge === "bottom" ? rest.y + rest.height - height : rest.y;
    return {
        side,
        edge,
        x: clamp(x, area.x, Math.max(area.x, area.x + area.width - width)),
        y: clamp(y, area.y, Math.max(area.y, area.y + area.height - height)),
        width,
        height
    };
}

function opening(rest, natural, width, height, others, area) {
    let best = null;
    let bestScore = Infinity;
    for (const side of ["left", "right"]) {
        for (const edge of ["top", "bottom"]) {
            const r = openFrom(rest, side, edge, width, height, area);
            const anchorX = side === "right" ? rest.x + rest.width - width : rest.x;
            const anchorY = edge === "bottom" ? rest.y + rest.height - height : rest.y;
            const pushed = Math.abs(r.x - anchorX) + Math.abs(r.y - anchorY);
            const covered = others.reduce((sum, o) => sum + overlapArea(r, o), 0);
            const turned = (side !== natural.side ? 1 : 0) + (edge !== natural.edge ? 1 : 0);
            const score = covered + pushed * 64 + turned;
            if (score < bestScore) {
                best = r;
                bestScore = score;
            }
        }
    }
    return best;
}
