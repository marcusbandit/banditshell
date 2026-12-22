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

function endPlaceOf(minutes) {
    return placeOf(minutes) || 1;
}

function dragged(place, step, closing) {
    const edge = step / DAY;
    return minutesAt(closing ? Math.max(edge, place) : Math.min(1 - edge, place), step);
}

function minutesAt(place, step) {
    const kept = Math.max(0, Math.min(1, place));
    return turn(Math.round((kept * DAY + DAY / 2) / step) * step);
}
