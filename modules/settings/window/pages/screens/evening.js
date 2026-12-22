.pragma library

const DAY = 1440;

function turn(minutes) {
    return ((Math.round(minutes) % DAY) + DAY) % DAY;
}

function fraction(at, from, to, fade) {
    const span = turn(to - from);
    const gone = turn(at - from);
    if (!span || gone >= span)
        return 0;
    const ramp = Math.max(1, fade);
    return Math.max(0, Math.min(1, gone / ramp, (span - gone) / ramp));
}

function placeOf(minutes) {
    return turn(minutes - DAY / 2) / DAY;
}

function minutesAt(place, step) {
    const kept = Math.max(0, Math.min(1, place));
    return turn(Math.min(DAY - step, Math.round(kept * DAY / step) * step) + DAY / 2);
}
