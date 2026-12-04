.pragma library

function share(value) {
    return typeof value === "number" && isFinite(value) ? Math.min(Math.max(value, 0), 1) : 0.5;
}

function placed(across, down, width, height, focus, ratio) {
    if (!(across > 0 && down > 0 && width > 0 && height > 0))
        return { x: 0, y: 0, width, height };
    const scale = Math.max(width / across, height / down);
    const w = across * scale;
    const h = down * scale;
    const snap = v => Math.round(v * ratio) / ratio;
    return {
        x: snap((width - w) * share(focus.x)),
        y: snap((height - h) * share(focus.y)),
        width: w,
        height: h
    };
}

function boxed(aspect, frame, width, height) {
    const wide = aspect > frame;
    return {
        width: wide ? height * frame : width,
        height: wide ? height : width / frame
    };
}

function focusAt(x, y, box, width, height) {
    const along = (at, size, room) => room - size > 0.5 ? share((at - size / 2) / (room - size)) : 0.5;
    return { x: along(x, box.width, width), y: along(y, box.height, height) };
}

function spills(aspect, frame) {
    return aspect > 0 && frame > 0 && Math.min(aspect / frame, frame / aspect) < 0.98;
}
