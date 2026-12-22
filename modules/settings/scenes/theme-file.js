.pragma library

const STOPS = ["void", "abyss", "dark", "plate", "body", "brushed", "edge", "lit", "pale", "silver", "chrome"];
const HUES = ["red", "green", "yellow", "blue", "magenta", "cyan"];
const HEX = /^#[0-9a-fA-F]{6}$/;

function coloursIn(text) {
    const out = {};
    for (const line of String(text ?? "").split("\n")) {
        if (/^\s*\[/.test(line))
            break;
        const said = line.match(/^\s*([\w-]+)\s*=\s*["']([^"']*)["']/);
        if (said && HEX.test(said[2]))
            out[said[1]] = said[2];
    }
    return out;
}

function themeFrom(text, card, spare) {
    const said = coloursIn(text);
    const own = (key, given, last) => said[key] ?? (HEX.test(String(given ?? "")) ? String(given) : String(last));
    const ramp = STOPS.map((stop, i) => said[`ramp_${stop}`] ?? String(spare.ramp[i]));
    if (!said.ramp_abyss && card?.background)
        ramp[1] = String(card.background);
    if (!said.ramp_silver && card?.foreground)
        ramp[9] = String(card.foreground);
    const hues = {};
    for (const hue of HUES)
        hues[hue] = own(hue, null, spare.hues[hue]);
    return {
        name: card?.name ?? "",
        ramp,
        dim: own("accent_dim", card?.dim, spare.dim),
        mid: own("accent_mid", card?.mid, spare.mid),
        bright: own("accent_bright", card?.bright, spare.bright),
        alarm: own("orange", card?.alarm, spare.alarm),
        hues
    };
}
