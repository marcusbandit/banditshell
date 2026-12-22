.pragma library

const STOPS = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120, 0];
const ORDER = ["lock", "screensOff", "sleep"];

function shareOf(minutes) {
    const end = STOPS.length - 1;
    if (!(minutes > 0))
        return 1;
    if (minutes <= STOPS[0])
        return 0;
    for (let i = 1; i < end; i++)
        if (minutes <= STOPS[i])
            return (i - 1 + (minutes - STOPS[i - 1]) / (STOPS[i] - STOPS[i - 1])) / end;
    return (end - 1) / end;
}

function stopAt(share) {
    return STOPS[Math.max(0, Math.min(STOPS.length - 1, Math.round(share * (STOPS.length - 1))))];
}

function stepped(minutes, by) {
    const end = STOPS.length - 1;
    const at = shareOf(minutes) * end;
    const next = by > 0 ? Math.floor(at + 0.001) + by : Math.ceil(at - 0.001) + by;
    return STOPS[Math.max(0, Math.min(end, next))];
}

function settled(times, name, minutes) {
    const out = Object.assign({}, times, { [name]: minutes });
    if (!(minutes > 0))
        return out;
    const at = ORDER.indexOf(name);
    ORDER.forEach((other, i) => {
        if (!(out[other] > 0))
            return;
        if (i < at && out[other] > minutes || i > at && out[other] < minutes)
            out[other] = minutes;
    });
    return out;
}
