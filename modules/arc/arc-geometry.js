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

function edgeCorners(phi, sign, facing, rIn, rOut, offset, outerCorner, innerCorner) {
    const u = along(phi, facing);
    const t = across(phi, facing);
    const n = {
        x: t.x * sign,
        y: t.y * sign
    };
    const mix = (a, b) => ({
            x: u.x * a + n.x * b,
            y: u.y * a + n.y * b
        });
    const co = outerCorner;
    const ao = Math.sqrt(Math.max(0, (rOut - co) * (rOut - co) - (offset + co) * (offset + co)));
    const outerCentre = mix(ao, offset + co);
    const outerLine = mix(ao, offset);
    const outerArc = {
        x: outerCentre.x * rOut / (rOut - co),
        y: outerCentre.y * rOut / (rOut - co)
    };
    const ci = innerCorner;
    const ai = Math.sqrt(Math.max(0, (rIn + ci) * (rIn + ci) - (offset + ci) * (offset + ci)));
    const innerCentre = mix(ai, offset + ci);
    const innerLine = mix(ai, offset);
    const innerArc = {
        x: innerCentre.x * rIn / (rIn + ci),
        y: innerCentre.y * rIn / (rIn + ci)
    };
    return {
        outerLine,
        outerArc,
        innerLine,
        innerArc
    };
}

function fitCorner(corner, rIn, rOut, from, to, gap) {
    const thick = Math.max(0, rOut - rIn);
    const arcWidth = Math.max(0, rIn * (to - from) - gap);
    return Math.max(0, Math.min(corner, thick / 2 - 0.5, arcWidth / 2 - 0.5));
}

function fmt(v) {
    return Math.round(v * 100) / 100;
}

function wedgePath(cx, cy, facing, rIn, rOut, from, to, gap, corner, innerCorner) {
    if (rOut <= rIn || to <= from)
        return "";
    const offset = gap / 2;
    const co = fitCorner(corner, rIn, rOut, from, to, gap);
    const ci = Math.min(fitCorner(innerCorner === undefined ? corner / 2 : innerCorner, rIn, rOut, from, to, gap), Math.max(0, rIn - 1));
    const start = edgeCorners(from, 1, facing, rIn, rOut, offset, co, ci);
    const end = edgeCorners(to, -1, facing, rIn, rOut, offset, co, ci);
    const s = facing < 0 ? 0 : 1;
    const back = 1 - s;
    const p = v => point(cx, cy, v, 1);
    const xy = v => `${fmt(p(v).x)} ${fmt(p(v).y)}`;
    const large = to - from > Math.PI ? 1 : 0;
    return [`M ${xy(start.outerArc)}`, `A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} ${s} ${xy(end.outerArc)}`, `A ${fmt(co)} ${fmt(co)} 0 0 ${s} ${xy(end.outerLine)}`, `L ${xy(end.innerLine)}`, `A ${fmt(ci)} ${fmt(ci)} 0 0 ${s} ${xy(end.innerArc)}`, `A ${fmt(rIn)} ${fmt(rIn)} 0 ${large} ${back} ${xy(start.innerArc)}`, `A ${fmt(ci)} ${fmt(ci)} 0 0 ${s} ${xy(start.innerLine)}`, `L ${xy(start.outerLine)}`, `A ${fmt(co)} ${fmt(co)} 0 0 ${s} ${xy(start.outerArc)}`, "Z"].join(" ");
}

function capsulePath(cx, cy, facing, rIn, rOut, from, to) {
    if (rOut <= rIn || to <= from)
        return "";
    const half = (rOut - rIn) / 2;
    const mid = rIn + half;
    const reach = half / mid;
    const lo = Math.min(from + reach, to - 0.0001);
    const hi = Math.max(to - reach, lo + 0.0001);
    const s = facing < 0 ? 0 : 1;
    const back = 1 - s;
    const at = (phi, r) => point(cx, cy, along(phi, facing), r);
    const xy = q => `${fmt(q.x)} ${fmt(q.y)}`;
    const large = hi - lo > Math.PI ? 1 : 0;
    return [`M ${xy(at(lo, rOut))}`, `A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} ${s} ${xy(at(hi, rOut))}`, `A ${fmt(half)} ${fmt(half)} 0 0 ${s} ${xy(at(hi, rIn))}`, `A ${fmt(rIn)} ${fmt(rIn)} 0 ${large} ${back} ${xy(at(lo, rIn))}`, `A ${fmt(half)} ${fmt(half)} 0 0 ${s} ${xy(at(lo, rOut))}`, "Z"].join(" ");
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

function holdProgress(elapsed, delay, quiet) {
    if (elapsed <= quiet)
        return 0;
    return clamp((elapsed - quiet) / Math.max(1, delay - quiet), 0, 1);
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

function paged(list, capacity, more) {
    if (list.length <= capacity)
        return list;
    return list.slice(0, capacity - 1).concat([more(list.slice(capacity - 1))]);
}

function levelAt(r, bounds, open, slack) {
    for (let k = open; k > 0; k--) {
        if (r >= bounds[k].inner - slack)
            return k;
    }
    return 0;
}
