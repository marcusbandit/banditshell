.pragma library

const DAY = 1440;
const NOON = 720;
const STEP = 15;

function wrap(minutes) {
    return ((Math.round(minutes) % DAY) + DAY) % DAY;
}

function shareOf(minutes) {
    return wrap(minutes - NOON) / DAY;
}

function minutesAt(share) {
    return wrap(NOON + Math.min(DAY - STEP, Math.round(Math.max(0, Math.min(1, share)) * DAY / STEP) * STEP));
}

function lengthOf(from, to) {
    return wrap(to - from);
}

function held(edge, wanted, from, to) {
    const next = wrap(wanted);
    if (edge === "from")
        return { from: next === wrap(to) ? wrap(to - STEP) : next, to: wrap(to) };
    return { from: wrap(from), to: next === wrap(from) ? wrap(from + STEP) : next };
}

function shifted(from, to, by) {
    const move = Math.round(by / STEP) * STEP;
    return { from: wrap(from + move), to: wrap(to + move) };
}

function pieces(from, to) {
    const start = shareOf(from);
    const end = shareOf(to);
    if (start < end)
        return [{ at: start, width: end - start }];
    return [{ at: 0, width: end }, { at: start, width: 1 - start }].filter(p => p.width > 0);
}

function inside(share, from, to) {
    return pieces(from, to).some(p => share >= p.at && share <= p.at + p.width);
}
