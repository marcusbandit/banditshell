.pragma library

function between(height, span, top, bottom) {
    var centred = (span - height) / 2;
    return {
        y: Math.round(Math.max(top, Math.min(centred, bottom - height))),
        fits: bottom - top >= height
    };
}

function rail(height, span, top, foot, reserve, gap) {
    var y = between(height, span, top, foot - reserve - gap).y;
    return {
        y: y,
        room: foot - y - height - gap
    };
}

function trayLimit(count, most, room, pitch) {
    var slots = pitch > 0 ? Math.max(1, Math.floor(room / pitch)) : Infinity;
    return count <= slots ? most : Math.min(most, Math.max(0, slots - 1));
}
