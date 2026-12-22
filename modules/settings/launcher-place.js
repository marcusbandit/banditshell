.pragma library

const ROWS = 10;
const HEADERS = 2;

function box(m) {
    const pitch = Math.max(m.row, m.icon + m.small * 2);
    const header = m.header + m.normal + m.small;
    const bar = m.large * 2 + m.field;
    const margin = m.inset + m.melt;
    const tallest = Math.min(m.height - margin * 2, bar + m.normal * 2 + 1 + pitch * ROWS + header * HEADERS);
    const wanted = m.height * Math.max(0, Math.min(1, m.at)) - bar / 2;
    const top = Math.max(margin, Math.min(m.height - margin - tallest, wanted));
    return { pitch, header, bar, margin, tallest, top, placed: (top + bar / 2) / Math.max(1, m.height) };
}
