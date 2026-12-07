.pragma library

const rise = { em: 0.065, omega: 5, damping: 0.93 };
const hop = { em: 0.035, shortest: 0.28, longest: 0.5 };
const swell = [[0, 0.95], [0.7, 1.0505], [1, 1]];
const scaleSpring = { frequency: 0.88, damping: 0.64 };
const wave = { scale: 0.14, from: 1, to: 2, stagger: 0.4, maxStagger: 0.4, maxPhase: 3 };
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

function spring(state, goal, dt) {
    if (!state || Math.abs(dt) > 0.25)
        return { p: goal, v: 0 };
    if (!(dt > 0))
        return state;
    const d = scaleSpring.damping;
    const w = scaleSpring.frequency * 2 * Math.PI;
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

function bump(since, length) {
    if (!(since > 0) || since >= length)
        return 0;
    return Math.sin(Math.PI * since / length);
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

function letterWave(widths, t, start, duration) {
    const n = Math.max(1, widths.length);
    const phase = Math.min(duration, wave.maxPhase);
    const stagger = Math.min(wave.stagger * duration / n, wave.maxStagger);
    const peakAt = 2 * duration / n;
    const extra = wave.scale * (Math.max(1, Math.min(duration / wave.from, wave.to / wave.from)) - 1);
    const peak = ease(Math.min(1, peakAt / phase));
    const since = t - start;

    const scale = [];
    const lift = [];
    for (let i = 0; i < n; i++) {
        const s = since - i * stagger;
        let p = 0;
        if (s > 0 && s < peakAt)
            p = ease(Math.min(1, s / phase));
        else if (s >= peakAt)
            p = peak * (1 - ease(Math.min(1, (s - peakAt) / phase)));
        scale.push(1 + extra * p);
        lift.push(riseStep(s));
    }

    const grow = scale.map((k, i) => (k - 1) * (widths[i] ?? 0) / 2);
    const shift = new Array(n).fill(0);
    const mid = n % 2 === 0 ? n / 2 - 0.5 : Math.floor(n / 2);
    const left = Number.isInteger(mid) ? mid - 1 : Math.floor(mid);
    const right = Number.isInteger(mid) ? mid + 1 : Math.ceil(mid);
    for (let i = left; i >= 0; i--) {
        let s = grow[i];
        if (i + 1 <= mid)
            s += grow[i + 1];
        if (i + 1 < mid)
            s += Math.abs(shift[i + 1]);
        shift[i] = -s / 2;
    }
    for (let i = right; i < n; i++) {
        let s = grow[i];
        if (i - 1 >= mid)
            s += grow[i - 1];
        if (i - 1 > mid)
            s += Math.abs(shift[i - 1]);
        shift[i] = s / 2;
    }
    return { scale: scale, shift: shift, lift: lift };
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
            const part = { text: s.text, from: s.from, fill: progress, scale: scale.p, spring: scale, lift: -rise.em * lifted * after, letters: null };
            const letterable = timed && !unsplittable.test(s.text) && t >= s.start - 0.5;
            if (letterable) {
                const times = letterTimes(s, split ? letterTail : 0);
                const step = times.length > 0 ? times[0].end - times[0].start : 0;
                const length = Math.max(hop.shortest, Math.min(hop.longest, step * 3));
                const motion = split && t >= s.start ? letterWave(letterWidths ? letterWidths(s.text) : times.map(() => 0), t, s.start, s.end - s.start) : null;
                part.letters = times.map((lt, n) => ({
                    fill: fill(lt.start, lt.end, t),
                    scale: motion ? 1 + (motion.scale[n] - 1) * after : 1,
                    shift: motion ? motion.shift[n] * after : 0,
                    lift: -hop.em * bump(t - lt.start, split ? Math.max(length, (lt.end - lt.start) * 1.5) : length)
                }));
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
