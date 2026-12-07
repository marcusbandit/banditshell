.pragma library

function level(rate) {
    return rate <= 0 ? "idle" : rate < 30 ? "some" : "constant";
}

function tally(rows, samples, keep) {
    const span = keep || 20;
    const before = Object.create(null);
    for (const row of rows || [])
        before[row.key] = row;
    return samples.filter(s => s.shown).map(s => {
        const rate = Math.max(0, s.frames - s.own);
        const history = ((before[s.key] || {}).history || []).concat([rate]).slice(-span);
        return { key: s.key, rate, history, level: level(rate), worst: Math.round(s.worst || 0), slow: s.slow || 0 };
    });
}
