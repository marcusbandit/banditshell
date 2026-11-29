.pragma library

function number(value) {
    const n = Number(value);
    return value === null || value === undefined || value === "" || !isFinite(n) ? NaN : n;
}

function whole(n) {
    const r = Math.round(n);
    return r === 0 ? 0 : r;
}

function facts(current, imperial) {
    if (!current)
        return null;
    const feels = number(imperial ? current.FeelsLikeF : current.FeelsLikeC);
    const wind = number(imperial ? current.windspeedMiles : current.windspeedKmph);
    const humidity = number(current.humidity);
    const direction = String(current.winddir16Point || "").trim();
    return {
        feels: isNaN(feels) ? "" : `${whole(feels)}°`,
        wind: isNaN(wind) ? "" : `${whole(wind)} ${imperial ? "mph" : "km/h"}${direction ? " " + direction : ""}`,
        humidity: isNaN(humidity) ? "" : `${whole(humidity)}%`
    };
}

function clockMinutes(text) {
    const m = String(text || "").trim().match(/(\d{1,2}):(\d{2})\s*(AM|PM)$/i);
    return m ? Number(m[1]) % 12 * 60 + (m[3].toUpperCase() === "PM" ? 720 : 0) + Number(m[2]) : NaN;
}

function placeOffset(current) {
    const here = clockMinutes(current && current.localObsDateTime);
    const utc = clockMinutes(current && current.observation_time);
    if (isNaN(here) || isNaN(utc))
        return null;
    let diff = here - utc;
    if (diff > 840)
        diff -= 1440;
    if (diff < -720)
        diff += 1440;
    return Math.round(diff / 15) * 15;
}

function slotTime(day, time) {
    const parts = String(day).split("-").map(Number);
    const clock = number(time);
    if (parts.length !== 3 || parts.some(p => !isFinite(p)) || isNaN(clock))
        return NaN;
    return Date.UTC(parts[0], parts[1] - 1, parts[2], Math.floor(clock / 100), clock % 100);
}

function sunTimes(day) {
    const sky = day && day.astronomy && day.astronomy[0];
    const rise = clockMinutes(sky && sky.sunrise);
    const set = clockMinutes(sky && sky.sunset);
    return isNaN(rise) || isNaN(set) ? null : { rise, set };
}

function dayOf(data, date) {
    const days = data && data.weather;
    return Array.isArray(days) ? days.find(d => String(d.date) === String(date)) || null : null;
}

function sun(data, date) {
    return sunTimes(dayOf(data, date));
}

function slotOf(day, slot, imperial, times) {
    const at = slotTime(day.date, slot.time);
    const temp = number(imperial ? slot.tempF : slot.tempC);
    if (isNaN(at) || isNaN(temp))
        return null;
    const rain = number(slot.chanceofrain);
    const hour = new Date(at).getUTCHours();
    const minute = hour * 60 + new Date(at).getUTCMinutes();
    return {
        at,
        hour,
        temp: whole(temp),
        code: isNaN(number(slot.weatherCode)) ? 0 : number(slot.weatherCode),
        rain: isNaN(rain) ? -1 : whole(rain),
        night: times ? minute < times.rise || minute >= times.set : hour < 6 || hour >= 20
    };
}

function hours(data, now, imperial, count) {
    const days = data && data.weather;
    const out = [];
    if (!Array.isArray(days))
        return out;
    const offset = placeOffset(data.current_condition && data.current_condition[0]);
    const there = now + (offset === null ? -new Date(now).getTimezoneOffset() : offset) * 60000;
    for (const day of days) {
        const times = sunTimes(day);
        for (const slot of day.hourly || []) {
            const made = slotOf(day, slot, imperial, times);
            if (!made || made.at + 3 * 3600000 <= there)
                continue;
            out.push(made);
            if (out.length >= count)
                return out;
        }
    }
    return out;
}

function dayHours(data, date, imperial) {
    const day = dayOf(data, date);
    if (!day)
        return [];
    const times = sunTimes(day);
    return (day.hourly || []).map(slot => slotOf(day, slot, imperial, times)).filter(Boolean);
}

function hourlyDates(data) {
    const days = data && data.weather;
    return Array.isArray(days) ? days.filter(d => d && d.date && (d.hourly || []).length > 0).map(d => String(d.date)) : [];
}
