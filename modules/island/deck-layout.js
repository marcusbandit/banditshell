.pragma library

const LONGEST_STEP = 1 / 30;

function plan(groups, entries, unfolded, folding, spare) {
    const rows = [];
    const add = (entry, group, head, spread, closing, shut) => {
        const above = rows[rows.length - 1];
        rows.push({
            index: rows.length,
            entry: entry,
            group: group,
            head: head,
            spread: spread,
            folding: closing && !head,
            leaving: !!entry.leaving,
            shut: shut && !head,
            tucks: !!group && !head && !entry.leaving,
            tally: 1,
            apart: !!group && !!above && above.group !== group && (spread || above.spread)
        });
    };
    if (!groups) {
        for (const entry of entries || [])
            add(entry, null, false, false, false, false);
    } else {
        for (const group of groups) {
            const spread = unfolded.includes(group.key);
            const closing = !spread && folding.includes(group.key);
            const first = rows.length;
            const shut = !spread && !closing;
            const listed = shut ? group.entries.filter((e, i) => i === 0 || i <= (spare || 0) && !e.leaving) : group.entries;
            listed.forEach((entry, i) => add(entry, group, i === 0, spread, closing, shut));
            if (rows[first])
                rows[first].tally = group.entries.filter(e => !e.leaving).length;
        }
    }
    const byEntry = new Map();
    for (const row of rows)
        byEntry.set(row.entry, row);
    let next = null;
    for (let i = rows.length - 1; i >= 0; i--) {
        rows[i].next = next;
        if (!rows[i].shut)
            next = rows[i];
    }
    let above = null;
    for (const row of rows) {
        row.above = above;
        if (!row.shut)
            above = row;
    }
    return { rows: rows, byEntry: byEntry };
}

function chase(value, target, speed, epsilon, dt, still) {
    const d = target - value;
    if (still || speed <= 0 || Math.abs(d) < epsilon)
        return target;
    return value + d * (1 - Math.exp(-speed * dt));
}

function travel(body, target, speed, epsilon, dt, still) {
    if (body.target !== target) {
        body.target = target;
        body.velocity = 0;
    }
    const x = body.value - target;
    const v = body.velocity;
    if (still || speed <= 0 || Math.abs(x) < epsilon && Math.abs(v) < epsilon * speed) {
        body.value = target;
        body.velocity = 0;
        return;
    }
    const t = Math.min(dt, LONGEST_STEP);
    const fall = Math.exp(-speed * t);
    const lean = v + speed * x;
    const next = (x + lean * t) * fall;
    if (next * x < 0) {
        body.value = target;
        body.velocity = 0;
        return;
    }
    body.velocity = (v - speed * lean * t) * fall;
    body.value = target + next;
}

function resting(body, target) {
    return body.value === target && body.velocity === 0;
}

function advance(rows, bodies, openings, front, pace, dt) {
    let moving = false;
    for (const key of Object.keys(openings)) {
        const opening = openings[key];
        travel(opening, opening.wanted, pace.travel, 0.004, dt, pace.still);
        moving = moving || !resting(opening, opening.wanted);
    }
    for (const row of rows) {
        const body = bodies.get(row.entry);
        if (!body)
            continue;
        const gap = row.apart ? pace.gap : 0;
        const lead = row.entry === front ? 1 : 0;
        const gone = row.leaving ? 1 : 0;
        body.arrival = chase(body.arrival, 1, pace.reveal, 0.004, dt, pace.still);
        body.departure = chase(body.departure, gone, pace.snap, 0.004, dt, pace.still);
        travel(body.gap, gap, pace.travel, 0.25, dt, pace.still);
        travel(body.step, lead, pace.travel, 0.004, dt, pace.still);
        moving = moving || body.arrival !== 1 || body.departure !== gone || !resting(body.gap, gap) || !resting(body.step, lead);
    }
    return moving;
}

function openOf(body) {
    return Math.max(0, body.arrival - body.departure);
}

function place(rows, bodies, openings, view) {
    const out = { list: 0, reach: 0, settled: 0, settledReach: 0, full: 0 };
    let i = 0;
    while (i < rows.length) {
        const row = rows[i];
        const body = bodies.get(row.entry);
        if (!row.tucks) {
            const full = body.height + body.gap.value;
            const settled = row.leaving ? 0 : body.height + (row.apart ? view.gap : 0);
            body.top = out.list;
            body.room = full * (view.sweeping ? 1 : openOf(body));
            body.high = view.fanned > 0 ? body.room : body.height;
            body.cardTop = body.gap.value;
            body.cut = view.fanned > 0 && body.high < full - 0.5;
            body.rest = body.top;
            out.list += body.room;
            out.reach += body.room;
            out.settled += settled;
            out.settledReach += settled;
            if (!row.leaving)
                out.full += body.height + Math.max(settled - body.height, body.gap.value);
            i++;
            continue;
        }
        const top = out.list;
        const opening = openings[row.group.key];
        const open = row.shut ? 0 : opening ? opening.value : 1;
        const closing = row.folding;
        let end = i;
        let whole = 0;
        while (end < rows.length && rows[end].tucks && rows[end].group === row.group) {
            const each = bodies.get(rows[end].entry);
            each.before = whole;
            whole += each.height + each.gap.value;
            end++;
        }
        const reach = Math.min(whole, Math.max(0, view.floor - top));
        const shown = open >= 1 ? whole : reach * open;
        const slid = Math.max(0, reach - shown);
        for (; i < end; i++) {
            const each = bodies.get(rows[i].entry);
            const full = each.height + each.gap.value;
            const from = each.before - slid;
            const head = Math.max(0, from);
            const foot = Math.min(shown, from + full);
            each.top = top + head;
            each.rest = top + each.before;
            each.high = Math.max(0, foot - head);
            each.room = Math.max(0, Math.min(full, shown - each.before));
            each.cardTop = from + each.gap.value - head;
            each.cut = each.high < full - 0.5;
            if (!row.shut)
                out.full += full;
        }
        out.list += shown;
        out.reach += Math.min(shown, reach);
        if (!closing && !row.shut) {
            out.settled += whole;
            out.settledReach += reach;
        }
    }
    return out;
}

function inside(row, body, from, to) {
    if (row.shut)
        return false;
    if (row.tucks)
        return body.rest < to && body.rest + body.height > from;
    return body.top < to && body.top + Math.max(1, body.room) > from;
}

function kindOf(entry) {
    return `${entry.shownBody ?? entry.body ? "body" : ""}${(entry.progress ?? -1) >= 0 ? " meter" : ""}`;
}

function unseenHeight(body, kind, known, fallback) {
    return body.kind === kind ? body.collapsedHeight : guess(known, kind, fallback);
}

function guess(known, kind, fallback) {
    if (known[kind] !== undefined)
        return known[kind];
    const all = Object.values(known);
    return all.length > 0 ? all.reduce((a, b) => a + b, 0) / all.length : fallback;
}
