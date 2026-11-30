.pragma library

const musicHosts = ["music.youtube.com", "open.spotify.com", "soundcloud.com", "bandcamp.com", "deezer.com", "tidal.com", "music.apple.com"];
const videoHosts = ["youtube.com", "youtu.be", "twitch.tv", "vimeo.com", "netflix.com", "dailymotion.com", "primevideo.com", "disneyplus.com", "crunchyroll.com"];
const musicApps = /spotify|tidal|deezer|rhythmbox|lollypop|elisa|amberol|strawberry|clementine|cantata|quodlibet|audacious|deadbeef|cider|feishin|sublime-?music|g4music|gapless|tauon|ncspot|spotube|mpd|cmus|psst/;
const videoApps = /mpv|vlc|celluloid|totem|showtime|haruna|smplayer|kodi|jellyfin|plex|clapper|anibeam|freetube|grayjay|stremio/;
const wideAt = 1.3;

function hostOf(url) {
    const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(String(url ?? ""));
    return m ? m[1].toLowerCase().replace(/^(?:www|m)\./, "") : "";
}

function within(host, list) {
    return list.some(h => host === h || host.endsWith(`.${h}`));
}

function namesOf(player) {
    const bus = /^org\.mpris\.MediaPlayer2\.([^.]+)/.exec(player?.bus ?? "");
    return [player?.entry, player?.identity, bus?.[1]].map(n => String(n ?? "").toLowerCase()).join(" ");
}

function settledKind(player) {
    const host = hostOf(player?.url);
    if (host && within(host, musicHosts))
        return "music";
    if (host && within(host, videoHosts))
        return "video";
    return musicApps.test(namesOf(player)) ? "music" : "";
}

function kindOf(player) {
    const settled = settledKind(player);
    if (settled)
        return settled;
    const aspect = Number(player?.aspect) || 0;
    if (aspect > 0)
        return aspect >= wideAt ? "video" : "music";
    return videoApps.test(namesOf(player)) ? "video" : "music";
}

function needsArt(player) {
    return settledKind(player) !== "music";
}

function band(lines) {
    const texts = [];
    const rowOf = [];
    for (const line of lines ?? []) {
        if (!line.gap && String(line.text ?? "").trim() !== "")
            texts.push(line.text);
        rowOf.push(texts.length - 1);
    }
    return { texts, rowOf };
}

function placeIn(lines, shape, index) {
    if (index < 0 || index >= shape.rowOf.length)
        return { row: -1, sung: false };
    const line = lines[index];
    return { row: shape.rowOf[index], sung: !line.gap && String(line.text ?? "").trim() !== "" };
}

function thumbAspect(aspect) {
    const a = Number(aspect);
    return a > 0 ? Math.max(1, Math.min(2.4, a)) : 16 / 9;
}
