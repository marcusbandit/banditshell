.pragma library

function spanFor(count, fill) {
    if (fill)
        return 176;
    if (count <= 3)
        return 100;
    return Math.min(176, 34 * count);
}

function radians(degrees) {
    return degrees * Math.PI / 180;
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function along(phi, facing) {
    return {
        x: facing * Math.cos(phi),
        y: Math.sin(phi)
    };
}

function across(phi, facing) {
    return {
        x: -facing * Math.sin(phi),
        y: Math.cos(phi)
    };
}

function polar(dx, dy, facing) {
    return {
        r: Math.hypot(dx, dy),
        phi: Math.atan2(dy, facing * dx)
    };
}

function layout(weights, span) {
    const list = weights.map(w => Math.max(0.0001, w));
    const total = list.reduce((a, b) => a + b, 0);
    const half = span / 2;
    let at = -half;
    return list.map(w => {
        const width = span * w / total;
        const slice = {
            from: at,
            to: at + width,
            mid: at + width / 2
        };
        at += width;
        return slice;
    });
}

function sliceAt(phi, slices) {
    if (!slices.length)
        return -1;
    if (phi < slices[0].from)
        return 0;
    for (let i = 0; i < slices.length; i++) {
        if (phi < slices[i].to)
            return i;
    }
    return slices.length - 1;
}

function point(cx, cy, v, scale) {
    return {
        x: cx + v.x * scale,
        y: cy + v.y * scale
    };
}

function fmt(v) {
    return Math.round(v * 100) / 100;
}

function superPoint(phi, n) {
    return [Math.pow(Math.cos(phi), 2 / n), Math.pow(Math.sin(phi), 2 / n)];
}

function superTangent(phi, n) {
    const k = 2 - 2 / n;
    return [-Math.pow(Math.sin(phi), k), Math.pow(Math.cos(phi), k)];
}

function superTurn(frac, n) {
    if (frac <= 0)
        return 0;
    if (frac >= 1)
        return Math.PI / 2;
    const k = 2 - 2 / n;
    return Math.atan(Math.pow(Math.tan(frac * Math.PI / 2), 1 / k));
}

function smoothCorner(entry, vertex, exit, power) {
    const n = Math.max(2, Math.min(12, power));
    const c = [entry.x + exit.x - vertex.x, entry.y + exit.y - vertex.y];
    const u = [vertex.x - exit.x, vertex.y - exit.y];
    const v = [vertex.x - entry.x, vertex.y - entry.y];
    const at = phi => {
        const q = superPoint(phi, n);
        return [c[0] + q[0] * u[0] + q[1] * v[0], c[1] + q[0] * u[1] + q[1] * v[1]];
    };
    const dir = phi => {
        const t = superTangent(phi, n);
        const x = t[0] * u[0] + t[1] * v[0];
        const y = t[0] * u[1] + t[1] * v[1];
        const m = Math.hypot(x, y) || 1;
        return [x / m, y / m];
    };
    let out = "";
    const pieces = 3;
    for (let i = 0; i < pieces; i++) {
        const a = superTurn(i / pieces, n);
        const b = superTurn((i + 1) / pieces, n);
        const p0 = at(a);
        const p1 = at(b);
        const mid = at((a + b) / 2);
        const t0 = dir(a);
        const t1 = dir(b);
        const dx = (mid[0] - (p0[0] + p1[0]) / 2) * 8 / 3;
        const dy = (mid[1] - (p0[1] + p1[1]) / 2) * 8 / 3;
        const det = t1[0] * t0[1] - t0[0] * t1[1];
        const ka = Math.abs(det) < 1e-9 ? 0 : (t1[0] * dy - dx * t1[1]) / det;
        const kb = Math.abs(det) < 1e-9 ? 0 : (t0[0] * dy - t0[1] * dx) / det;
        out += ` C ${fmt(p0[0] + ka * t0[0])} ${fmt(p0[1] + ka * t0[1])} ${fmt(p1[0] - kb * t1[0])} ${fmt(p1[1] - kb * t1[1])} ${fmt(p1[0])} ${fmt(p1[1])}`;
    }
    return out;
}

function wedgePath(cx, cy, facing, rIn, rOut, from, to, gap, corner, innerCorner, power) {
    if (rOut <= rIn || to <= from)
        return "";
    const offset = gap / 2;
    const n = power === undefined ? 5 : power;
    const thick = rOut - rIn;
    const lean = r => Math.asin(clamp(offset / Math.max(0.0001, r), 0, 1));
    const outFrom = from + lean(rOut);
    const outTo = to - lean(rOut);
    const inFrom = from + lean(rIn);
    const inTo = to - lean(rIn);
    if (inTo <= inFrom || outTo <= outFrom)
        return "";
    const po = Math.max(0, Math.min(corner, thick * 0.45, (outTo - outFrom) * rOut * 0.45));
    const pi = Math.max(0, Math.min(innerCorner === undefined ? corner * 0.45 : innerCorner, thick * 0.45, (inTo - inFrom) * rIn * 0.45, rIn - 1));
    const on = (phi, r) => point(cx, cy, along(phi, facing), r);
    const radial = (a, phi, r, d) => {
        const v = on(phi, r);
        const u = along(a, facing);
        return {
            x: v.x + u.x * d,
            y: v.y + u.y * d
        };
    };
    const xy = q => `${fmt(q.x)} ${fmt(q.y)}`;
    const s = facing < 0 ? 0 : 1;
    const back = 1 - s;
    const large = to - from > Math.PI ? 1 : 0;
    const start = on(outFrom + po / rOut, rOut);
    const outEnd = on(outTo - po / rOut, rOut);
    const toOut = radial(to, outTo, rOut, -po);
    const toIn = radial(to, inTo, rIn, pi);
    const inEnd = on(inTo - pi / rIn, rIn);
    const inStart = on(inFrom + pi / rIn, rIn);
    const fromIn = radial(from, inFrom, rIn, pi);
    const fromOut = radial(from, outFrom, rOut, -po);
    return [`M ${xy(start)}`, `A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} ${s} ${xy(outEnd)}`, smoothCorner(outEnd, on(outTo, rOut), toOut, n), `L ${xy(toIn)}`, smoothCorner(toIn, on(inTo, rIn), inEnd, n), `A ${fmt(rIn)} ${fmt(rIn)} 0 ${large} ${back} ${xy(inStart)}`, smoothCorner(inStart, on(inFrom, rIn), fromIn, n), `L ${xy(fromOut)}`, smoothCorner(fromOut, on(outFrom, rOut), start, n), "Z"].join(" ");
}

function segmentPath(cx, cy, facing, rIn, rOut, from, to, startCorner, endCorner) {
    if (rOut <= rIn || to <= from)
        return "";
    const half = (rOut - rIn) / 2;
    let a = clamp(startCorner, 0, half);
    let b = clamp(endCorner, 0, half);
    const reach = (c, r) => Math.asin(clamp(c / Math.max(0.0001, r), 0, 1));
    const need = Math.max(reach(a, rOut - a) + reach(b, rOut - b), reach(a, rIn + a) + reach(b, rIn + b));
    if (need > to - from) {
        const k = (to - from) / need * 0.999;
        a *= k;
        b *= k;
    }
    const at = (phi, r) => point(cx, cy, along(phi, facing), r);
    const xy = q => `${fmt(q.x)} ${fmt(q.y)}`;
    const s = facing < 0 ? 0 : 1;
    const back = 1 - s;
    const oa = reach(a, rOut - a);
    const ob = reach(b, rOut - b);
    const ia = reach(a, rIn + a);
    const ib = reach(b, rIn + b);
    const large = to - from > Math.PI ? 1 : 0;
    return [`M ${xy(at(from + oa, rOut))}`, `A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} ${s} ${xy(at(to - ob, rOut))}`, `A ${fmt(b)} ${fmt(b)} 0 0 ${s} ${xy(at(to, (rOut - b) * Math.cos(ob)))}`, `L ${xy(at(to, (rIn + b) * Math.cos(ib)))}`, `A ${fmt(b)} ${fmt(b)} 0 0 ${s} ${xy(at(to - ib, rIn))}`, `A ${fmt(rIn)} ${fmt(rIn)} 0 ${large} ${back} ${xy(at(from + ia, rIn))}`, `A ${fmt(a)} ${fmt(a)} 0 0 ${s} ${xy(at(from, (rIn + a) * Math.cos(ia)))}`, `L ${xy(at(from, (rOut - a) * Math.cos(oa)))}`, `A ${fmt(a)} ${fmt(a)} 0 0 ${s} ${xy(at(from + oa, rOut))}`, "Z"].join(" ");
}

function bands(count, span, gap, midRadius, cap) {
    const out = [];
    const step = span / Math.max(1, count);
    const inset = ((Math.max(gap, 4) + 4) / 2) / Math.max(1, midRadius);
    const end = (cap || 0) / Math.max(1, midRadius);
    for (let k = 0; k < count; k++) {
        const from = -span / 2 + k * step;
        const to = from + step;
        const top = from + inset;
        const bottom = to - inset;
        const room = Math.max(0, (bottom - top) / 2 - 0.0001);
        out.push({
            from,
            to,
            top,
            bottom,
            high: top + Math.min(end, room),
            low: bottom - Math.min(end, room)
        });
    }
    return out;
}

function bandAt(phi, list) {
    for (let i = 0; i < list.length; i++) {
        if (phi >= list[i].from && phi < list[i].to)
            return i;
    }
    if (list.length && phi < list[0].from)
        return 0;
    return list.length - 1;
}

function bandValue(phi, band) {
    const high = band.high ?? band.top;
    const low = band.low ?? band.bottom;
    return clamp((low - phi) / (low - high), 0, 1);
}

function valueAngle(value, band) {
    const high = band.high ?? band.top;
    const low = band.low ?? band.bottom;
    return low - clamp(value, 0, 1) * (low - high);
}

function originY(y, top, bottom, reach, span, above, margin) {
    const lean = reach * Math.sin(Math.min(Math.PI / 2, span / 2));
    const lo = top + above + lean + margin;
    const hi = bottom - lean - margin;
    if (lo > hi)
        return (top + bottom) / 2;
    return clamp(y, lo, hi);
}

function toLevel(value, from, to) {
    return from + clamp(value, 0, 1) * (to - from);
}

function fromLevel(level, from, to) {
    if (to === from)
        return 0;
    return clamp((level - from) / (to - from), 0, 1);
}

function dampingFor(stiffness, ratio) {
    return 2 * ratio * Math.sqrt(stiffness);
}

function ringBounds(level, ring, gap, thick) {
    if (level <= 0)
        return {
            inner: 0,
            outer: ring
        };
    const inner = ring + gap + (level - 1) * (thick + gap);
    return {
        inner,
        outer: inner + thick
    };
}

function roomAt(originY, top, bottom, radius, margin) {
    const lean = v => Math.min(radians(88), Math.asin(clamp(v / Math.max(1, radius), -1, 1)));
    return {
        up: lean(originY - top - margin),
        down: lean(bottom - margin - originY)
    };
}

function ringCapacity(up, down, slot) {
    return Math.max(2, Math.floor((up + down + 0.00002) / slot));
}

function ringLayout(count, centre, slot, up, down) {
    const width = count * slot;
    const from = clamp(centre - width / 2, -up, Math.max(-up, down - width));
    const out = [];
    for (let i = 0; i < count; i++)
        out.push({
            from: from + i * slot,
            to: from + (i + 1) * slot,
            mid: from + (i + 0.5) * slot
        });
    return out;
}

function levelAt(r, bounds, open, slack) {
    for (let k = open; k > 0; k--) {
        if (r >= bounds[k].inner - slack)
            return k;
    }
    return 0;
}

function segmentDistance(px, py, ax, ay, bx, by) {
    const dx = bx - ax;
    const dy = by - ay;
    const len = dx * dx + dy * dy;
    const t = len > 0 ? clamp(((px - ax) * dx + (py - ay) * dy) / len, 0, 1) : 0;
    return Math.hypot(px - ax - t * dx, py - ay - t * dy);
}

function sectorDistance(x, y, sector, facing) {
    const p = polar(x, y, facing);
    if (p.phi >= sector.from && p.phi <= sector.to)
        return p.r < sector.inner ? sector.inner - p.r : p.r > sector.outer ? p.r - sector.outer : 0;
    const edge = a => {
        const u = along(a, facing);
        return segmentDistance(x, y, u.x * sector.inner, u.y * sector.inner, u.x * sector.outer, u.y * sector.outer);
    };
    return Math.min(edge(sector.from), edge(sector.to));
}

function labelClear(cx, cy, width, height, sectors, gap, facing) {
    const half = height / 2;
    const length = Math.max(0, width - height);
    const samples = Math.max(1, Math.ceil(length / 3));
    for (let i = 0; i <= samples; i++) {
        const x = cx - length * i / samples;
        for (const s of sectors) {
            if (sectorDistance(x, cy, s, facing) < half + gap)
                return false;
        }
    }
    return true;
}

function labelReach(phi, width, height, sectors, gap, facing) {
    const u = along(phi, facing);
    const clear = d => labelClear(u.x * d, u.y * d, width, height, sectors, gap, facing);
    let d = 0;
    while (d < 4000 && !clear(d))
        d += 8;
    let lo = Math.max(0, d - 8);
    while (d - lo > 0.5) {
        const mid = (lo + d) / 2;
        if (clear(mid))
            d = mid;
        else
            lo = mid;
    }
    return d;
}

function hitLevel(r, bounds, open, slack, reach) {
    if (r < bounds[0].inner || r > bounds[open].outer + reach)
        return -1;
    for (let k = open; k > 0; k--) {
        if (r >= bounds[k].inner - slack)
            return k;
    }
    return 0;
}
