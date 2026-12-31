.pragma library

function overlaps(x, y, w, h, area) {
    return x < area.x + area.width && x + w > area.x && y < area.y + area.height && y + h > area.y;
}

function inside(x, y, w, h, area) {
    return x >= area.x && y >= area.y && x + w <= area.x + area.width && y + h <= area.y + area.height;
}

function reaches(x, y, w, h, region, clear, reach, everywhere) {
    if (w <= 0 || h <= 0)
        return false;
    if (region && region.width > 0 && region.height > 0 && !overlaps(x, y, w, h, region))
        return false;
    if (everywhere || !clear || clear.width <= 0 || clear.height <= 0)
        return true;
    const pad = Math.max(0, reach || 0);
    const kept = {
        x: clear.x + pad,
        y: clear.y + pad,
        width: clear.width - 2 * pad,
        height: clear.height - 2 * pad
    };
    if (kept.width <= 0 || kept.height <= 0)
        return true;
    return !inside(x, y, w, h, kept);
}

function retryAfter(misses) {
    return Math.min(30000, 250 * Math.pow(2, Math.min(misses, 10)));
}
