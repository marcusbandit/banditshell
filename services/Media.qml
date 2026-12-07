pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.components
import "player-choice.js" as PlayerChoice
import "track-artists.js" as TrackArtists

Singleton {
    id: root

    readonly property var players: (Mpris.players?.values ?? []).filter(p => !(p.dbusName ?? "").includes("playerctld"))

    property MprisPlayer chosen: null
    property MprisPlayer recent: null

    readonly property var browserName: /^org\.mpris\.MediaPlayer2\.(?:firefox|zen|chromium|chrome|google-chrome|brave|vivaldi|opera|edge|librewolf|floorp)(?:\.|$)/
    readonly property var watchPath: /^\/(?:watch|shorts\/|live\/|embed\/)/

    function urlOf(player: MprisPlayer): string {
        return String(player?.metadata?.["xesam:url"] ?? "");
    }

    function hostOf(url: string): string {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(url);
        return m ? m[1].toLowerCase().replace(/^(?:www|m)\./, "") : "";
    }

    function pathOfUrl(url: string): string {
        const m = /^[a-z][a-z0-9+.-]*:\/\/[^\/?#]+(\/[^?#]*)?/i.exec(url);
        return m?.[1] ?? "/";
    }

    function isBrowser(player: MprisPlayer): bool {
        return root.browserName.test(player?.dbusName ?? "");
    }

    function isPreview(player: MprisPlayer): bool {
        const url = root.urlOf(player);
        if (!url || !root.isBrowser(player) || player.lengthSupported && player.length > 0)
            return false;
        return root.hostOf(url) === "youtube.com" && !root.watchPath.test(root.pathOfUrl(url));
    }

    function rank(player: MprisPlayer): int {
        if (!player?.trackTitle)
            return 0;
        return root.isPreview(player) ? 1 : 2;
    }

    readonly property MprisPlayer active: PlayerChoice.shown(root.players, root.chosen, root.recent, p => root.rank(p))

    PersistentProperties {
        id: kept

        reloadableId: "media"

        property string recent: ""

        onLoaded: {
            if (root.recent)
                kept.recent = root.recent.dbusName ?? "";
            else
                root.recent = root.players.find(p => p.dbusName === kept.recent) ?? null;
        }
    }

    readonly property var siteNames: ({
            "music.youtube.com": "YouTube Music",
            "youtube.com": "YouTube",
            "youtu.be": "YouTube",
            "soundcloud.com": "SoundCloud",
            "bandcamp.com": "Bandcamp",
            "twitch.tv": "Twitch",
            "open.spotify.com": "Spotify",
            "netflix.com": "Netflix",
            "vimeo.com": "Vimeo"
        })

    function sourceOf(player: MprisPlayer): string {
        if (!player)
            return "";
        if (!root.isBrowser(player))
            return player.identity || "";
        const host = root.hostOf(root.urlOf(player));
        const known = Object.keys(root.siteNames).find(k => host === k || host.endsWith(`.${k}`));
        return known ? root.siteNames[known] : host || player.identity || "";
    }

    readonly property string source: root.sourceOf(root.active)
    readonly property var choices: root.players.filter(p => root.rank(p) > 0)

    property var owners: ({})

    function namesOf(player: MprisPlayer): var {
        const bus = /^org\.mpris\.MediaPlayer2\.([^.]+)/.exec(player?.dbusName ?? "");
        return [player?.desktopEntry, player?.identity, bus?.[1]].map(n => String(n ?? "").toLowerCase()).filter(n => n.length > 1);
    }

    function frontness(player: MprisPlayer): string {
        const win = Hypr.activeClient ?? Hyprland.toplevels.values.find(t => t.lastIpcObject?.focusHistoryID === 0) ?? null;
        if (!player || !win)
            return "back";
        const box = win.lastIpcObject ?? {};
        const owner = root.owners[player.dbusName ?? ""] ?? 0;
        const cls = String(box.class || box.initialClass || "").toLowerCase();
        const kin = !!cls && root.namesOf(player).some(n => cls === n || cls.endsWith(`.${n}`) || cls.startsWith(`${n}-`));
        if (!(owner > 0 && owner === box.pid) && !kin)
            return root.owners[player.dbusName ?? ""] === undefined ? "unsure" : "back";
        if (!root.isBrowser(player))
            return "front";
        const title = String(win.title || box.title || "").toLowerCase();
        const track = String(player.trackTitle ?? "").toLowerCase();
        return track && title.includes(track) ? "front" : "unsure";
    }

    onPlayersChanged: owning.ask()

    Process {
        id: owning

        property bool again: false

        function ask(): void {
            if (owning.running) {
                owning.again = true;
                return;
            }
            const names = root.players.map(p => p.dbusName ?? "").filter(n => n);
            if (names.length === 0) {
                root.owners = {};
                return;
            }
            owning.command = ["sh", "-c", "for n do printf '%s ' \"$n\"; busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus GetConnectionUnixProcessID s \"$n\" 2>/dev/null || echo; done", "sh", ...names];
            owning.running = true;
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const line of text.split("\n")) {
                    const m = /^(\S+) u (\d+)$/.exec(line.trim());
                    if (m)
                        next[m[1]] = Number(m[2]);
                }
                root.owners = next;
                if (owning.again) {
                    owning.again = false;
                    owning.ask();
                }
            }
        }
    }

    readonly property bool available: !!active
    readonly property bool playing: !!active?.isPlaying

    readonly property bool hasTrack: !!active?.trackTitle

    readonly property string title: active?.trackTitle || "nothing playing"
    readonly property string artist: active?.trackArtist || ""
    readonly property string album: active?.trackAlbum || ""
    readonly property string app: active?.identity || ""
    readonly property string artUrl: (active?.trackArtUrl || "").replace("https://open.spotify.com/image/", "https://i.scdn.co/image/")
    readonly property string artists: TrackArtists.shown(root.artistsFound[root.spotifyId], root.artist)
    readonly property string spotifyId: TrackArtists.spotifyIdOf(root.trackId)
    property var artistsFound: ({})

    onSpotifyIdChanged: root.lookUpArtists()

    function lookUpArtists(): void {
        const id = root.spotifyId;
        if (!id || id in root.artistsFound || id === artistLookup.failed || artistLookup.running)
            return;
        artistLookup.id = id;
        artistLookup.command = ["curl", "-fsSL", "--max-time", "10", `https://open.spotify.com/embed/track/${id}`];
        artistLookup.running = true;
    }

    Process {
        id: artistLookup

        property string id: ""
        property string failed: ""

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "") {
                    artistLookup.failed = artistLookup.id;
                    return;
                }
                const found = Object.assign({}, root.artistsFound);
                const keys = Object.keys(found);
                if (keys.length >= 64)
                    delete found[keys[0]];
                found[artistLookup.id] = TrackArtists.fromEmbed(text);
                root.artistsFound = found;
            }
        }

        onExited: Qt.callLater(root.lookUpArtists)
    }

    readonly property string trackId: root.pathOf(active?.metadata?.["mpris:trackid"])

    function pathOf(value: var): string {
        if (!value)
            return "";
        const text = String(value);
        const wrapped = /QDBusObjectPath\("([^"]*)"\)/.exec(text);
        return wrapped ? wrapped[1] : text;
    }
    readonly property bool isAdvert: root.trackId.includes("/ad/") || root.trackId.startsWith("spotify:ad:")
    readonly property bool isEpisode: root.trackId.includes("/episode/") || root.trackId.startsWith("spotify:episode:")

    readonly property string trackKey: `${root.active?.dbusName ?? ""}/${root.active?.uniqueId ?? 0}`
    property string lastPlayer: ""

    function started(player: MprisPlayer): void {
        if (root.rank(player) < 2)
            return;
        root.recent = player;
        kept.recent = player.dbusName ?? "";
        if (root.chosen !== player)
            root.chosen = null;
    }

    Instantiator {
        model: root.players

        delegate: Connections {
            required property MprisPlayer modelData

            target: modelData

            function onIsPlayingChanged(): void {
                if (modelData.isPlaying)
                    root.started(modelData);
            }

            function onMetadataChanged(): void {
                if (modelData.isPlaying && root.recent !== modelData)
                    root.started(modelData);
            }
        }
    }

    function choose(player: MprisPlayer): void {
        root.chosen = player;
    }

    function cycle(step: int): void {
        const list = root.choices;
        if (list.length < 2)
            return;
        const at = Math.max(0, list.indexOf(root.active));
        root.chosen = list[(at + step + list.length) % list.length];
    }

    readonly property real seekGuard: 2500
    readonly property real freshWindow: 3000

    property real anchor: 0
    property real anchorAt: Date.now()
    property bool runs: false
    property real anchorRate: 1
    property real lastSeekAt: 0
    property real freshUntil: 0

    readonly property real rate: root.active?.rate > 0 ? root.active.rate : 1
    readonly property bool loopsTrack: root.active?.loopState === MprisLoopState.Track

    function now(): real {
        let t = root.anchor;
        if (root.runs)
            t += (Date.now() - root.anchorAt) / 1000 * root.anchorRate;
        if (root.length > 0)
            t = root.loopsTrack && t >= root.length ? t % root.length : Math.min(root.length, t);
        return Math.max(0, t);
    }

    property real position: 0

    function place(seconds: real): void {
        root.anchor = Math.max(0, seconds);
        root.anchorAt = Date.now();
        root.lastDrift = 0;
        root.runs = !!root.active?.isPlaying;
        root.anchorRate = root.active?.rate > 0 ? root.active.rate : 1;
        root.position = root.now();
        root.armEnd();
    }

    onRateChanged: root.place(root.now())

    function hear(reported: real): void {
        const now = Date.now();
        if (now < root.freshUntil) {
            root.place(reported);
            return;
        }
        if (now - root.lastSeekAt < root.seekGuard)
            return;
        if (Math.abs(reported - root.now()) > 0.35)
            root.place(reported);
    }

    readonly property real playerPosition: active?.position ?? 0

    onPlayerPositionChanged: root.hear(root.playerPosition)

    onTrackKeyChanged: {
        const player = root.active?.dbusName ?? "";
        const switched = player !== root.lastPlayer;
        root.lastPlayer = player;

        root.heldLength = 0;
        root.adoptLength();
        root.freshUntil = Date.now() + root.freshWindow;
        root.lastSeekAt = 0;
        root.place(switched ? root.active?.position ?? 0 : 0);
    }

    onPlayingChanged: {
        root.position = root.now();
        root.place(root.position);

        if (!root.playing && Date.now() - root.lastSeekAt > 2000)
            root.adoptLength();
    }

    Component.onCompleted: {
        root.lastPlayer = root.active?.dbusName ?? "";
        const playing = root.players.find(p => p.isPlaying && root.rank(p) > 1);
        if (playing)
            root.started(playing);
        root.adoptLength();
        root.place(root.active?.position ?? 0);
        owning.ask();
        root.lookUpArtists();
    }

    property real heldLength: 0

    readonly property real reportedLength: root.active?.lengthSupported ? root.active.length : 0

    onReportedLengthChanged: {
        if (root.heldLength === 0 || Date.now() < root.freshUntil)
            root.adoptLength();
    }

    function adoptLength(): void {
        const reported = root.active?.lengthSupported ? root.active.length : 0;
        if (reported > 5)
            root.heldLength = reported;
    }

    readonly property real length: root.heldLength

    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    function progressNow(): real {
        return root.length > 0 ? Math.max(0, Math.min(1, root.now() / root.length)) : 0;
    }

    onLengthChanged: root.armEnd()
    onLoopsTrackChanged: root.armEnd()

    function toggle(): void {
        if (!active)
            return;
        if (active.isPlaying && active.canPause)
            active.pause();
        else if (active.canPlay)
            active.play();
    }

    function next(): void {
        if (active?.canGoNext)
            active.next();
    }

    function previous(): void {
        if (active?.canGoPrevious)
            active.previous();
    }

    readonly property bool canRaise: !!active?.canRaise

    function raise(): void {
        if (active?.canRaise)
            active.raise();
    }

    readonly property bool canShuffle: !!active?.canControl && !!active?.shuffleSupported
    readonly property bool shuffle: !!active?.shuffle

    function toggleShuffle(): void {
        if (root.canShuffle)
            active.shuffle = !active.shuffle;
    }

    readonly property bool canLoop: !!active?.canControl && !!active?.loopSupported
    readonly property int loop: active?.loopState ?? MprisLoopState.None

    function cycleLoop(): void {
        if (!root.canLoop)
            return;
        const order = [MprisLoopState.None, MprisLoopState.Playlist, MprisLoopState.Track];
        active.loopState = order[(order.indexOf(active.loopState) + 1) % order.length];
    }

    readonly property bool canSeek: !!active?.canSeek

    function seekTo(seconds: real): void {
        if (!active?.canSeek)
            return;
        const target = root.length > 0 ? Math.max(0, Math.min(root.length, seconds)) : Math.max(0, seconds);
        root.lastSeekAt = Date.now();
        root.freshUntil = 0;
        root.place(target);
        active.position = target;
        verify.restart();
    }

    Timer {
        id: verify

        interval: root.seekGuard + 250

        onTriggered: root.sync()
    }

    function seekBy(offset: real): void {
        root.seekTo(root.now() + offset);
    }

    function timeLabel(seconds: real): string {
        if (!isFinite(seconds) || seconds < 0)
            return "";
        const total = Math.floor(seconds);
        const h = Math.floor(total / 3600);
        const m = Math.floor(total / 60) % 60;
        const s = total % 60;
        const ss = s.toString().padStart(2, "0");
        return h > 0 ? `${h}:${m.toString().padStart(2, "0")}:${ss}` : `${m}:${ss}`;
    }

    property bool overrun: false

    function armEnd(): void {
        ending.stop();
        root.overrun = false;
        if (!root.playing || root.length <= 0 || root.loopsTrack)
            return;
        const left = (root.length - 0.05 - root.now()) / root.anchorRate;
        ending.interval = Math.max(0, left * 1000) + root.seekGuard;
        ending.start();
    }

    Timer {
        id: ending

        onTriggered: {
            root.position = root.now();
            root.overrun = true;
            root.sync();
        }
    }

    Backoff {
        base: root.seekGuard
        cap: 60000
        running: root.overrun && root.playing
        onDue: root.sync()
    }

    function sync(): void {
        root.ask(false);
    }

    function syncClosely(): void {
        root.ask(true);
    }

    property bool askAgain: false
    property real lastDrift: 0

    function ask(close: bool): void {
        if (!root.active)
            return;
        if (probe.running) {
            if (!close)
                root.askAgain = true;
            return;
        }
        probe.close = close;
        probe.key = root.trackKey;
        probe.playing = root.playing;
        probe.askedAt = Date.now();
        probe.running = true;
    }

    function closeCorrection(drift: real): real {
        const previous = root.lastDrift;
        root.lastDrift = drift;
        if (Math.abs(drift) > 1)
            return Math.abs(previous - drift) < 0.25 ? drift : 0;
        if (Math.abs(drift) < 0.06 || Math.abs(previous) < 0.06 || Math.sign(previous) !== Math.sign(drift))
            return 0;
        return Math.sign(drift) * Math.min(Math.abs(drift), Math.abs(previous));
    }

    Timer {
        id: confirmJump

        interval: 300

        onTriggered: root.syncClosely()
    }

    Process {
        id: probe

        property string key: ""
        property bool playing: false
        property real askedAt: 0
        property bool close: false

        onRunningChanged: {
            if (!running && root.askAgain) {
                root.askAgain = false;
                Qt.callLater(root.sync);
            }
        }

        command: ["busctl", "--user", "get-property", root.active?.dbusName ?? "", "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position"]

        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim().match(/^x\s+(-?\d+)$/);
                if (!m || probe.key !== root.trackKey || probe.playing !== root.playing)
                    return;
                if (probe.askedAt - root.lastSeekAt < root.seekGuard)
                    return;
                const lag = root.playing ? (Date.now() - probe.askedAt) / 2000 : 0;
                const heard = parseInt(m[1], 10) / 1e6 + lag;
                const drift = heard - root.now();
                if (probe.close) {
                    const correction = root.closeCorrection(drift);
                    if (correction !== 0)
                        root.place(root.now() + correction);
                    else if (Math.abs(drift) > 1)
                        confirmJump.restart();
                } else if (Math.abs(drift) > 0.35)
                    root.place(heard);
            }
        }
    }
}
