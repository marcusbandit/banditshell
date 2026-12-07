.pragma library

const rise = { em: 0.065, omega: 5, damping: 0.93 };
const swell = [[0, 0.95], [0.7, 1.0505], [1, 1]];
const scaleSpring = { frequency: 0.88, damping: 0.64 };
const letterSwell = [[0, 0.95], [0.6, 1.3], [1, 1]];
const letterLift = [[0, 0.01], [0.7, -0.1], [1, 0]];
const liftSpring = { frequency: 1.45, damping: 0.4 };
const glowCurve = [[0, 0], [0.15, 1], [0.6, 1], [1, 0]];
const letterSpring = { frequency: 2.2, damping: 0.55 };
const heldFor = 1;
const letterTail = 0.25;

function riseStep(seconds) {
    if (!(seconds > 0))
        return 0;
    const a = rise.omega;
    const d = rise.damping;
    const decay = Math.exp(-d * a * seconds);
    if (decay < 1e-4)
        return 1;
    const o = a * Math.sqrt(1 - d * d);
    return 1 - decay * (Math.cos(o * seconds) + d * a / o * Math.sin(o * seconds));
}

function bezier(x1, y1, x2, y2) {
    const cx = 3 * x1;
    const bx = 3 * (x2 - x1) - cx;
    const ax = 1 - cx - bx;
    const cy = 3 * y1;
    const by = 3 * (y2 - y1) - cy;
    const ay = 1 - cy - by;
    const xAt = s => ((ax * s + bx) * s + cx) * s;
    const yAt = s => ((ay * s + by) * s + cy) * s;
    const slope = s => (3 * ax * s + 2 * bx) * s + cx;
    return x => {
        if (x <= 0)
            return 0;
        if (x >= 1)
            return 1;
        let s = x;
        for (let i = 0; i < 8; i++) {
            const off = xAt(s) - x;
            if (Math.abs(off) < 1e-6)
                return yAt(s);
            const d = slope(s);
            if (Math.abs(d) < 1e-6)
                break;
            s = Math.min(1, Math.max(0, s - off / d));
        }
        let lo = 0;
        let hi = 1;
        s = x;
        while (hi - lo > 1e-6) {
            if (xAt(s) < x)
                lo = s;
            else
                hi = s;
            s = (lo + hi) / 2;
        }
        return yAt(s);
    };
}

const ease = bezier(0.25, 0.1, 0.25, 1);

function curve(points, x) {
    if (x <= points[0][0])
        return points[0][1];
    for (let i = 1; i < points.length; i++) {
        const [x1, y1] = points[i];
        if (x <= x1) {
            const [x0, y0] = points[i - 1];
            const f = (x - x0) / (x1 - x0);
            return y0 + (y1 - y0) * f * f * (3 - 2 * f);
        }
    }
    return points[points.length - 1][1];
}

function spring(state, goal, dt, tuning) {
    if (!state || Math.abs(dt) > 0.25)
        return { p: goal, v: 0 };
    if (!(dt > 0))
        return state;
    const d = (tuning ?? scaleSpring).damping;
    const w = (tuning ?? scaleSpring).frequency * 2 * Math.PI;
    const decay = Math.exp(-d * w * dt);
    const root = Math.sqrt(1 - d * d);
    const c = Math.cos(w * root * dt);
    const s = Math.sin(w * root * dt);
    const off = state.p - goal;
    const p = (off * (c + d / root * s) + state.v * s / (w * root)) * decay + goal;
    const v = (state.v * (c - d / root * s) - off * w / root * s) * decay;
    return { p: p, v: v };
}

function fill(start, end, t) {
    if (t <= start)
        return 0;
    if (t >= end)
        return 1;
    return (t - start) / Math.max(0.001, end - start);
}

const unsplittable = new RegExp("[\u0300-\u036f\u0590-\u08ff\u0900-\u0dff\u0e00-\u0fff\u1000-\u109f\u1780-\u17ff\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af\ufb1d-\ufdff\ufe70-\ufeff\ud800-\udfff]");

function held(syllable) {
    return syllable.end - syllable.start >= heldFor && syllable.text.length >= 2 && !unsplittable.test(syllable.text);
}

function rightToLeft(text) {
    return /[\u0590-\u08ff\ufb1d-\ufdff\ufe70-\ufeff]/.test(text);
}

function syllables(word) {
    if (!word.parts || word.parts.length === 0)
        return [{ text: word.text, from: 0, start: word.start, end: word.end }];
    const out = [];
    let at = 0;
    for (const p of word.parts) {
        out.push({ text: word.text.slice(at, at + p.size), from: at, start: p.start, end: p.end });
        at += p.size;
    }
    if (at < word.text.length && out.length > 0)
        out[out.length - 1].text += word.text.slice(at);
    return out.filter(s => s.text !== "");
}

function letterTimes(syllable, tail) {
    const letters = syllable.text.length;
    const end = Math.max(syllable.start + 0.05, syllable.end - tail);
    const step = (end - syllable.start) / Math.max(1, letters);
    const out = [];
    for (let i = 0; i < letters; i++)
        out.push({ start: syllable.start + i * step, end: syllable.start + (i + 1) * step });
    return out;
}

function settle(t, lineEnd) {
    return t > lineEnd ? 1 - riseStep(t - lineEnd) : 1;
}

function motions(words, t, lineEnd, previous, dt, timed, letterWidths) {
    const out = [];
    const after = settle(t, lineEnd);
    let lifted = 1;
    for (let i = 0; i < words.length; i++) {
        const parts = [];
        const list = syllables(words[i]);
        for (let k = 0; k < list.length; k++) {
            const s = list[k];
            const progress = fill(s.start, s.end, t);
            const split = timed && held(s);
            const goal = t < s.start ? swell[0][1] : split || t >= s.end ? 1 : curve(swell, progress);
            const scale = spring(previous?.[i]?.parts?.[k]?.spring ?? null, goal, dt);
            lifted = Math.min(lifted, riseStep(t - s.start));
            const part = { text: s.text, from: s.from, fill: progress, scale: scale.p, spring: scale, lift: -rise.em * lifted * after, glow: t > s.start && t < s.end ? curve(glowCurve, progress) : 0, letters: null };
            if (split && t >= s.start) {
                const times = letterTimes(s, letterTail);
                const before = previous?.[i]?.parts?.[k]?.letters;
                part.glow = 0;
                part.letters = times.map((lt, n) => {
                    const p = fill(lt.start, lt.end, t);
                    const size = spring(before?.[n]?.spring ?? null, curve(letterSwell, p), dt, letterSpring);
                    const up = spring(before?.[n]?.upSpring ?? null, curve(letterLift, p), dt, liftSpring);
                    return {
                        fill: p,
                        scale: size.p,
                        spring: size,
                        upSpring: up,
                        shift: 0,
                        lift: up.p,
                        glow: t > lt.start && t < lt.end + 0.3 ? curve(glowCurve, Math.min(1, (t - lt.start) / (lt.end + 0.3 - lt.start))) : 0
                    };
                });
            }
            parts.push(part);
        }
        out.push({ parts: parts });
    }
    return out;
}

function balance(layout, widths, space, room, joined) {
    const greedy = layout(widths, space, room, joined);
    if (greedy.length <= 1)
        return greedy;
    let lo = Math.max(...widths);
    let hi = room;
    let best = greedy;
    for (let i = 0; i < 18 && hi - lo > 0.5; i++) {
        const mid = (lo + hi) / 2;
        const rows = layout(widths, space, mid, joined);
        if (rows.length <= greedy.length) {
            best = rows;
            hi = mid;
        } else
            lo = mid;
    }
    return best;
}
