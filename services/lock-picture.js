.pragma library

function pictureAt(pictures, current, turn) {
    const list = (pictures || []).filter(p => !!p);
    if (turn <= 0 || list.length === 0)
        return current;
    const start = list.indexOf(current);
    if (start < 0)
        return list[(turn - 1) % list.length];
    return list[(start + turn) % list.length];
}
