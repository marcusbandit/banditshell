.pragma library

function searchAt(value) {
    return Math.max(0, Math.min(1, value));
}

function restTop(height, value, barOffset, margin, tallest) {
    var top = height * searchAt(value) - barOffset;
    return Math.max(margin, Math.min(height - margin - tallest, top));
}

function pageWidth(usual, wide, screenWidth, screenHeight, room) {
    if (!wide)
        return Math.round(usual);
    var half = Math.min(screenWidth, screenHeight * 16 / 9) / 2;
    return Math.round(Math.max(usual, Math.min(room, half)));
}
