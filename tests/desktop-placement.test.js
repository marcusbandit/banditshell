const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");

function lib(file, names) {
    const src = fs.readFileSync(path.join(ROOT, file), "utf8").replace(/^\.pragma .*$/m, "");
    return new Function(`${src}\nreturn { ${names.join(", ")} };`)();
}

const Place = lib("modules/desktop/placement.js", ["topLeft", "placeAt", "stacked", "validSize", "isPlace", "badgeSide", "grid", "span", "boxOf", "snapPlace", "crowds", "freeSpot", "opening", "hiddenBy", "cellSpan", "sizeKey", "restOf", "choicesOf", "cellsOf", "reclaim", "ranked", "pushed", "gapAround", "filled", "aside"]);
const Facts = lib("modules/desktop/weather-facts.js", ["facts", "hours", "sun", "dayHours", "hourlyDates"]);
const Glyphs = lib("modules/desktop/weather-icon.js", ["look"]);

const area = { x: 40, y: 30, width: 1000, height: 600 };

test("a widget dropped right of centre anchors to the right edge and keeps that gap", () => {
    const place = Place.placeAt(800, 100, 200, 100, area);
    assert.deepStrictEqual(place, { side: "right", edge: "top", x: 40, y: 70 });
    assert.deepStrictEqual(Place.topLeft(place, 200, 100, area), { x: 800, y: 100 });
});

test("a right-anchored widget grows to the left when it gets wider", () => {
    const place = { side: "right", edge: "top", x: 40, y: 70 };
    assert.strictEqual(Place.topLeft(place, 400, 100, area).x, 600);
});

test("a bottom-anchored widget grows upwards", () => {
    const place = Place.placeAt(100, 500, 200, 100, area);
    assert.strictEqual(place.edge, "bottom");
    assert.strictEqual(Place.topLeft(place, 200, 300, area).y, 300);
});

test("a widget dropped past the edge is pulled back inside the area", () => {
    const place = Place.placeAt(-500, 900, 200, 100, area);
    assert.deepStrictEqual(place, { side: "left", edge: "bottom", x: 0, y: 0 });
    assert.deepStrictEqual(Place.topLeft(place, 200, 100, area), { x: 40, y: 530 });
});

test("a widget too big for its spot is shifted to stay on screen", () => {
    const place = { side: "left", edge: "top", x: 900, y: 550 };
    assert.deepStrictEqual(Place.topLeft(place, 300, 200, area), { x: 740, y: 430 });
});

test("unplaced widgets stack in their column, skipping hidden ones", () => {
    const heights = { clock: 200, weather: 0, media: 80, system: 120 };
    assert.deepStrictEqual(Place.stacked("clock", heights, 10), { side: "right", edge: "top", x: 0, y: 0 });
    assert.deepStrictEqual(Place.stacked("media", heights, 10), { side: "right", edge: "top", x: 0, y: 210 });
    assert.deepStrictEqual(Place.stacked("limits", heights, 10), { side: "left", edge: "top", x: 0, y: 130 });
});

test("an unknown size falls back", () => {
    assert.strictEqual(Place.validSize("huge", "medium"), "medium");
});

const grid = Place.grid({ x: 0, y: 0, width: 984, height: 584 }, 32, 16);

test("the grid stretches its pitch so the area ends on a cell", () => {
    assert.strictEqual(grid.px, 1000 / 31);
    assert.strictEqual(grid.py, 600 / 19);
});

test("a widget box covers whole cells, so neighbours one gap apart line up", () => {
    const g = Place.grid({ x: 0, y: 0, width: 304, height: 304 }, 32, 16);
    assert.strictEqual(Place.span(100, g.px, g.gap), 4 * 32 - 16);
    assert.strictEqual(Place.span(112, g.px, g.gap), 112);
    assert.strictEqual(Place.span(0, g.px, g.gap), 0);
    assert.deepStrictEqual(Place.boxOf(100, 40, g), { width: 112, height: 48 });
});

test("a saved place snaps to the nearest cell from its anchored edges", () => {
    const g = Place.grid({ x: 0, y: 0, width: 304, height: 304 }, 32, 16);
    assert.deepStrictEqual(Place.snapPlace({ side: "right", edge: "top", x: 50, y: 15 }, g), { side: "right", edge: "top", x: 64, y: 0 });
});

test("two boxes one gap apart do not crowd; closer ones do", () => {
    const a = { x: 0, y: 0, width: 112, height: 112 };
    assert.strictEqual(Place.crowds(a, { x: 128, y: 0, width: 112, height: 112 }, 16), false);
    assert.strictEqual(Place.crowds(a, { x: 96, y: 0, width: 112, height: 112 }, 16), true);
});

test("a drop onto another widget lands on the nearest free cell", () => {
    const g = Place.grid({ x: 0, y: 0, width: 496, height: 496 }, 32, 16);
    const taken = [{ x: 0, y: 0, width: 240, height: 240 }];
    assert.deepStrictEqual(Place.freeSpot(0, 0, 112, 112, [], g), { x: 0, y: 0 });
    const spot = Place.freeSpot(40, 10, 112, 112, taken, g);
    assert.deepStrictEqual(spot, { x: 256, y: 0 });
    assert.strictEqual(Place.crowds({ ...spot, width: 112, height: 112 }, taken[0], 16), false);
});

test("an opening widget grows from its anchored corner when nothing is in the way", () => {
    const area = { x: 0, y: 0, width: 1000, height: 600 };
    const rest = { x: 700, y: 0, width: 300, height: 100 };
    assert.deepStrictEqual(Place.opening(rest, { side: "right", edge: "top" }, 500, 400, [], area), { side: "right", edge: "top", x: 500, y: 0, width: 500, height: 400 });
});

test("an opening widget turns to the corner that covers the fewest neighbours", () => {
    const area = { x: 0, y: 0, width: 1000, height: 1000 };
    const rest = { x: 400, y: 400, width: 200, height: 200 };
    const below = [{ x: 400, y: 640, width: 200, height: 200 }];
    const open = Place.opening(rest, { side: "left", edge: "top" }, 400, 400, below, area);
    assert.strictEqual(open.edge, "bottom");
    assert.strictEqual(open.y, 200);
});

test("a saved place must name its edges and offsets", () => {
    assert.ok(Place.isPlace({ side: "left", edge: "bottom", x: 1, y: 2 }));
    assert.ok(!Place.isPlace({ side: "middle", edge: "top", x: 1, y: 2 }));
    assert.ok(!Place.isPlace({ side: "left", edge: "top", x: "a", y: 2 }));
    assert.ok(!Place.isPlace({ side: "left", edge: "top", x: "12", y: 0 }));
    assert.ok(!Place.isPlace(null));
});

test("the pin sits on the corner facing away from the anchored edge", () => {
    assert.strictEqual(Place.badgeSide({ side: "right" }), "left");
    assert.strictEqual(Place.badgeSide({ side: "left" }), "right");
});

test("weather facts read feels-like, wind and humidity in the chosen units", () => {
    const now = { FeelsLikeC: "-1", FeelsLikeF: "30", windspeedKmph: "9", windspeedMiles: "6", winddir16Point: "ESE", humidity: "82" };
    assert.deepStrictEqual(Facts.facts(now, false), { feels: "-1°", wind: "9 km/h ESE", humidity: "82%" });
    assert.deepStrictEqual(Facts.facts(now, true), { feels: "30°", wind: "6 mph ESE", humidity: "82%" });
    assert.deepStrictEqual(Facts.facts({ FeelsLikeC: "-0.4" }, false), { feels: "0°", wind: "", humidity: "" });
    assert.strictEqual(Facts.facts(null, false), null);
});

const day = (date, temps) => ({ date, hourly: temps.map((t, i) => ({ time: String(i * 300), tempC: String(t), weatherCode: "113", chanceofrain: String(i * 10) })) });
const twoDays = { weather: [day("2026-03-04", [1, 2, 3, 4, 5, 6, 7, 8]), day("2026-03-05", [9, 10, 11, 12, 13, 14, 15, 16])] };

test("hourly slots start at the current three-hour block until it ends, then run into tomorrow", () => {
    const at = (h, m) => new Date(2026, 2, 4, h, m).getTime();
    assert.deepStrictEqual(Facts.hours(twoDays, at(19, 30), false, 4).map(s => [s.hour, s.temp]), [[18, 7], [21, 8], [0, 9], [3, 10]]);
    assert.deepStrictEqual(Facts.hours(twoDays, at(20, 59), false, 2).map(s => s.hour), [18, 21]);
    assert.deepStrictEqual(Facts.hours(twoDays, at(21, 0), false, 2).map(s => s.hour), [21, 0]);
    assert.strictEqual(Facts.hours(twoDays, at(19, 30), false, 1)[0].rain, 60);
    assert.deepStrictEqual(Facts.hours({}, at(19, 30), false, 4), []);
});

test("hourly slots follow the clock of the weather's place, not the machine's", () => {
    const place = Object.assign({ current_condition: [{ localObsDateTime: "2026-03-04 01:30 PM", observation_time: "06:30 PM" }] }, twoDays);
    const now = Date.UTC(2026, 2, 4, 18, 30);
    assert.deepStrictEqual(Facts.hours(place, now, false, 3).map(s => s.hour), [12, 15, 18]);
});

const sky = (date, rise, set) => Object.assign(day(date, [1, 2, 3, 4, 5, 6, 7, 8]), { astronomy: [{ sunrise: rise, sunset: set }] });

test("sunrise and sunset read wttr's twelve-hour times for the asked day", () => {
    const data = { weather: [sky("2026-03-04", "07:58 AM", "03:52 PM"), sky("2026-03-05", "12:05 AM", "12:30 PM")] };
    assert.deepStrictEqual(Facts.sun(data, "2026-03-04"), { rise: 478, set: 952 });
    assert.deepStrictEqual(Facts.sun(data, "2026-03-05"), { rise: 5, set: 750 });
    assert.strictEqual(Facts.sun(data, "2026-03-06"), null);
    assert.strictEqual(Facts.sun({ weather: [sky("2026-03-04", "No sunrise", "03:52 PM")] }, "2026-03-04"), null);
    assert.strictEqual(Facts.sun(null, "2026-03-04"), null);
});

test("an hour counts as night outside that day's sunrise and sunset, else outside six to eight", () => {
    const data = { weather: [sky("2026-03-04", "07:58 AM", "03:52 PM")] };
    assert.deepStrictEqual(Facts.dayHours(data, "2026-03-04", false).map(s => [s.hour, s.night]), [[0, true], [3, true], [6, true], [9, false], [12, false], [15, false], [18, true], [21, true]]);
    assert.deepStrictEqual(Facts.dayHours(twoDays, "2026-03-04", false).map(s => s.night), [true, true, false, false, false, false, false, true]);
});

test("a picked day lists all its slots, and only days with slots can be picked", () => {
    assert.deepStrictEqual(Facts.dayHours(twoDays, "2026-03-05", false).map(s => s.temp), [9, 10, 11, 12, 13, 14, 15, 16]);
    assert.deepStrictEqual(Facts.dayHours(twoDays, "2026-03-09", false), []);
    assert.deepStrictEqual(Facts.hourlyDates({ weather: [day("2026-03-04", [1]), { date: "2026-03-05", hourly: [] }] }), ["2026-03-04"]);
});

test("weather icons colour only the parts that are not cloud", () => {
    const tones = name => Glyphs.look(name).map(l => l.tone);
    assert.deepStrictEqual(tones("rainy"), ["plain", "rain"]);
    assert.deepStrictEqual(tones("weather_snowy"), ["plain", "snow"]);
    assert.deepStrictEqual(tones("partly_cloudy_night"), ["moon", "plain"]);
    assert.deepStrictEqual(tones("cloud"), ["plain"]);
    assert.deepStrictEqual(tones("sunny"), ["sun"]);
});

test("the default stack, measured in whole cells, stays on the grid and never crowds", () => {
    const g = Place.grid({ x: 0, y: 0, width: 1000, height: 800 }, 32, 16);
    const heights = { clock: Place.boxOf(220, 90, g).height, weather: Place.boxOf(220, 150, g).height };
    const weather = Place.stacked("weather", heights, g.gap);
    const snapped = Place.snapPlace(weather, g);
    assert.strictEqual(snapped.y, weather.y);
    const clockBox = { x: 0, y: 0, width: 220, height: heights.clock };
    const weatherBox = { x: 0, y: snapped.y, width: 220, height: heights.weather };
    assert.strictEqual(Place.crowds(clockBox, weatherBox, g.gap), false);
});

test("a card counts as hidden only when windows cover every part of it", () => {
    const card = { x: 100, y: 100, width: 200, height: 100 };
    assert.strictEqual(Place.hiddenBy(card, [{ x: 0, y: 0, width: 1000, height: 800 }]), true);
    assert.strictEqual(Place.hiddenBy(card, [{ x: 0, y: 0, width: 200, height: 800 }, { x: 200, y: 0, width: 800, height: 800 }]), true);
    assert.strictEqual(Place.hiddenBy(card, [{ x: 0, y: 0, width: 195, height: 800 }, { x: 205, y: 0, width: 800, height: 800 }]), false);
    assert.strictEqual(Place.hiddenBy(card, [{ x: 150, y: 120, width: 50, height: 50 }]), false);
    assert.strictEqual(Place.hiddenBy(card, []), false);
    assert.strictEqual(Place.hiddenBy({ x: 0, y: 0, width: 0, height: 0 }, [{ x: 0, y: 0, width: 10, height: 10 }]), false);
});

test("a size outside a widget's own forms falls back", () => {
    assert.strictEqual(Place.validSize("strip", "medium"), "strip");
    assert.strictEqual(Place.validSize("strip", "medium", ["small", "medium", "large"]), "medium");
});

test("a cell span covers whole cells less one gap, so it snaps back to the same count", () => {
    const g = Place.grid({ x: 0, y: 0, width: 1000, height: 600 }, 30, 10);
    const width = Place.cellSpan(15, g.px, g.gap);
    assert.strictEqual(Place.boxOf(width, width, g).width, width);
    assert.strictEqual(Math.round((width + g.gap) / g.px), 15);
});

const queue = [{ key: "idle", label: "Queue empty", fallback: "small" }, { key: "busy", label: "Building", fallback: "medium" }];
const player = [{ key: "playing", label: "Playing", fallback: "" }, { key: "idle", label: "Nothing playing", fallback: "hidden", hides: true }];
const three = ["small", "medium", "large"];

test("a widget with states rests at the size picked for the state it is in", () => {
    const sizes = { "builds@busy": "large" };
    assert.strictEqual(Place.restOf(sizes, "builds", queue, "busy", "medium", three), "large");
    assert.strictEqual(Place.restOf(sizes, "builds", queue, "idle", "medium", three), "small");
    assert.strictEqual(Place.restOf({}, "builds", queue, "busy", "medium", three), "medium");
});

test("a state with no fallback rests where the widget rested before it had states", () => {
    assert.strictEqual(Place.restOf({ media: "medium" }, "media", player, "playing", "small", three), "medium");
    assert.strictEqual(Place.restOf({}, "media", player, "playing", "small", three), "small");
});

test("hidden is only kept for a state that allows it", () => {
    assert.strictEqual(Place.restOf({}, "media", player, "idle", "small", three), "hidden");
    assert.strictEqual(Place.restOf({ "media@idle": "medium" }, "media", player, "idle", "small", three), "medium");
    assert.strictEqual(Place.restOf({ "builds@idle": "hidden" }, "builds", queue, "idle", "medium", three), "small");
    assert.strictEqual(Place.restOf({ "builds@idle": "strip" }, "builds", queue, "idle", "medium", three), "small");
});

test("a widget without states keeps its plain size and key", () => {
    assert.strictEqual(Place.restOf({ clock: "large" }, "clock", [], "", "medium", three), "large");
    assert.strictEqual(Place.sizeKey("clock", [], ""), "clock");
    assert.strictEqual(Place.sizeKey("builds", queue, "idle"), "builds@idle");
    assert.strictEqual(Place.sizeKey("builds", queue, "gone"), "builds");
});

test("the options list hidden only where the state allows it", () => {
    assert.deepStrictEqual(Place.choicesOf(queue[0], three), three);
    assert.deepStrictEqual(Place.choicesOf(player[1], three), [...three, "hidden"]);
});

test("a widget pushed by a growing neighbour goes back home once it shrinks", () => {
    const g = Place.grid({ x: 0, y: 0, width: 496, height: 496 }, 32, 16);
    const below = { x: 0, y: 128, width: 112, height: 112 };
    const small = { x: 0, y: 0, width: 112, height: 112 };
    const tall = { x: 0, y: 0, width: 112, height: 240 };
    const away = Place.pushed(["media", "clock"], { media: tall, clock: below }, g);
    assert.deepStrictEqual(Object.keys(away), ["clock"]);
    assert.strictEqual(Place.crowds({ ...away.clock, width: 112, height: 112 }, tall, 16), false);
    assert.deepStrictEqual(Place.pushed(["media", "clock"], { media: small, clock: below }, g), {});
});

test("the widget ranked first keeps its home and the later one moves", () => {
    const g = Place.grid({ x: 0, y: 0, width: 496, height: 496 }, 32, 16);
    const homes = { a: { x: 0, y: 0, width: 240, height: 112 }, b: { x: 128, y: 0, width: 112, height: 112 } };
    assert.deepStrictEqual(Object.keys(Place.pushed(["a", "b"], homes, g)), ["b"]);
    assert.deepStrictEqual(Object.keys(Place.pushed(["b", "a"], homes, g)), ["a"]);
});

test("a widget that changes size at home claims first; a pushed one does not", () => {
    const before = { clock: "15x6", media: "15x4", builds: "15x4" };
    assert.deepStrictEqual(Place.reclaim(["clock", "builds"], before, { ...before, media: "15x9" }, []), ["media", "clock", "builds"]);
    assert.deepStrictEqual(Place.reclaim(["clock", "builds"], before, { ...before, media: "15x9" }, ["media"]), ["clock", "builds"]);
    assert.deepStrictEqual(Place.reclaim(["clock"], before, before, []), ["clock"]);
    assert.deepStrictEqual(Place.reclaim([], {}, { clock: "15x6" }, []), ["clock"]);
});

test("claimed widgets rank first, the rest keep their own order", () => {
    assert.deepStrictEqual(Place.ranked(["clock", "weather", "media"], ["media", "gone"]), ["media", "clock", "weather"]);
});

test("a widget's size in cells ignores the grid stretching", () => {
    const wide = Place.grid({ x: 0, y: 0, width: 1000, height: 600 }, 32, 16);
    const narrow = Place.grid({ x: 0, y: 0, width: 990, height: 600 }, 32, 16);
    assert.strictEqual(Place.cellsOf(Place.boxOf(220, 90, wide), wide), Place.cellsOf(Place.boxOf(220, 90, narrow), narrow));
});

test("a pushed place keeps the anchor of the widget's home", () => {
    assert.deepStrictEqual(Place.placeAt(100, 100, 200, 100, area, { side: "right", edge: "bottom" }), { side: "right", edge: "bottom", x: 740, y: 430 });
});

test("a filling widget grows up and down into the free gap, never over a neighbour", () => {
    const g = Place.grid({ x: 0, y: 0, width: 1000, height: 1000 }, 100, 0);
    const above = { x: 0, y: 0, width: 300, height: 200 };
    const below = { x: 0, y: 700, width: 300, height: 100 };
    const filled = Place.filled({ x: 0, y: 400, width: 300, height: 100 }, [above, below], g, 100);
    assert.deepStrictEqual(filled, { x: 0, y: 200, width: 300, height: 500 });
});

test("a filling widget ignores neighbours in other columns", () => {
    const g = Place.grid({ x: 0, y: 0, width: 1000, height: 1000 }, 100, 0);
    const aside = { x: 500, y: 0, width: 300, height: 900 };
    assert.deepStrictEqual(Place.gapAround({ x: 0, y: 400, width: 300, height: 100 }, [aside], g), { y: 0, height: 1000 });
});

test("widgets under the settings window step beside it together, and take a widget in their way along", () => {
    const room = { x: 0, y: 0, width: 5000, height: 1000 };
    const cover = { x: 3700, y: 0, width: 1300, height: 1000 };
    const right = { x: 4500, y: 0, width: 500, height: 300 };
    const under = { x: 4000, y: 400, width: 1000, height: 300 };
    const near = { x: 3000, y: 400, width: 500, height: 300 };
    const far = { x: 0, y: 0, width: 400, height: 100 };
    assert.deepStrictEqual(Place.aside([right, null, under, near, far], cover, room, 20), [-1320, 0, -1320, -1320, 0]);
    assert.deepStrictEqual(Place.aside([right, far], null, room, 20), [0, 0]);
});

test("a step aside never leaves the screen", () => {
    const room = { x: 0, y: 0, width: 1000, height: 1000 };
    const wide = { x: 100, y: 0, width: 900, height: 300 };
    assert.deepStrictEqual(Place.aside([wide], { x: 600, y: 0, width: 400, height: 1000 }, room, 20), [-100]);
    assert.deepStrictEqual(Place.aside([{ x: 0, y: 0, width: 300, height: 300 }], { x: 0, y: 0, width: 400, height: 1000 }, room, 20), [420]);
});
