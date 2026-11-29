.pragma library

var EM = 960;

var WHOLE = [-480, -480, 1440, 1440];
var CLOUD_PART = [-480, -480, 1440, 650];
var FALLING_PART = [-480, 650, 1440, 1440];

var DAY_CLOUD = [[131, 496, 345, 547], [103, 547, 370, 593], [96, 593, 478, 640], [96, 640, 503, 687], [103, 687, 504, 733], [131, 733, 497, 784]];
var NIGHT_CLOUD = [[109, 506, 372, 567], [75, 567, 404, 623], [66, 623, 517, 680], [66, 680, 534, 737], [75, 737, 534, 793], [109, 793, 521, 854]];

var BEHIND_CLOUD = {
    partly_cloudy_day: ["sun", DAY_CLOUD],
    partly_cloudy_night: ["moon", NIGHT_CLOUD]
};

var UNDER_CLOUD = {
    rainy: "rain",
    weather_mix: "rain",
    weather_snowy: "snow",
    cloudy_snowing: "snow",
    thunderstorm: "sun"
};

var ALONE = {
    sunny: "sun",
    clear_night: "moon",
    rainy_heavy: "rain",
    rainy_light: "rain",
    snowing: "snow",
    ac_unit: "snow"
};

function layer(glyph, tone, clip, box) {
    return {
        glyph: glyph,
        tone: tone,
        clip: clip || [WHOLE],
        box: box || [0, 0, EM, EM]
    };
}

function sunEvent(rising) {
    return [layer("wb_twilight", "sun", [[300, 355, 660, 392], [190, 392, 770, 645]]), layer("wb_twilight", "plain", [[60, 712, 900, 808]]), layer(rising ? "keyboard_arrow_up" : "keyboard_arrow_down", "plain", [WHOLE], [120, -150, 840, 570])];
}

function look(name) {
    const behind = BEHIND_CLOUD[name];
    if (behind)
        return [layer(name, behind[0]), layer(name, "plain", behind[1])];
    if (UNDER_CLOUD[name])
        return [layer(name, "plain", [CLOUD_PART]), layer(name, UNDER_CLOUD[name], [FALLING_PART])];
    if (name === "sunrise" || name === "sunset")
        return sunEvent(name === "sunrise");
    return [layer(name, ALONE[name] || "plain")];
}
