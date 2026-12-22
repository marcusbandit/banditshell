pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "wallpaper-library.js" as Library
import "wallpaper-paths.js" as Paths
import "../components/cover.js" as Cover

Singleton {
    id: root

    readonly property string shipped: Quickshell.shellPath("assets/wallpapers/")

    SharedService {
        id: link

        name: "wallpaper"
        owner: root
        acts: ["replayOn", "setFrom", "setFromAll", "installCutout"]
        keys: ["cutout"]
    }

    function expand(path: string): string {
        return Paths.expand(path, Quickshell.env("HOME"), root.shipped);
    }

    function stored(path: string): string {
        return path.startsWith(root.shipped) ? `shipped:${path.slice(root.shipped.length)}` : path;
    }

    readonly property string dir: root.expand(Config.values.wallpaper.dir)

    property var aliases: ({})

    function normalise(path: string): string {
        if (!path || root.available.indexOf(path) >= 0)
            return path;
        return root.aliases[path] ?? path;
    }

    readonly property string fallback: `${root.shipped}moonrise.png`

    readonly property string configured: Config.ready ? root.normalise(root.expand(Config.values.wallpaper.current)) : ""

    property string verified: ""
    property string missing: ""

    readonly property string current: Library.shown({
        ready: Config.ready,
        unreadable: Config.unreadable,
        want: root.configured,
        missing: root.missing,
        verified: root.verified,
        available: root.available,
        fallback: root.fallback
    })

    onConfiguredChanged: root.verify()

    function verify(): void {
        const want = root.configured;
        if (!want || prober.running || want === root.verified || want === root.missing || root.available.indexOf(want) >= 0)
            return;
        prober.path = want;
        prober.exec(["test", "-e", want]);
    }

    Process {
        id: prober

        property string path: ""

        onExited: code => {
            if (code === 0)
                root.verified = prober.path;
            else
                root.missing = prober.path;
            if (prober.path !== root.configured)
                root.verify();
        }
    }

    Process {
        id: stillThere

        property string path: ""
        property string next: ""

        function check(path: string): void {
            if (stillThere.running) {
                stillThere.next = path;
                return;
            }
            stillThere.path = path;
            stillThere.next = "";
            stillThere.exec(["test", "-e", path]);
        }

        onExited: code => {
            if (code !== 0 && stillThere.path === root.configured)
                root.missing = stillThere.path;
            if (stillThere.next)
                stillThere.check(stillThere.next);
        }
    }

    readonly property var perScreen: Config.values.wallpaper.perScreen ?? ({})

    function hasOwn(screen: string): bool {
        return !!(screen && root.perScreen[screen]);
    }

    function currentOn(screen: string): string {
        return root.normalise(root.expand(root.perScreen[screen] ?? "")) || root.current;
    }

    readonly property var formats: Paths.FORMATS

    readonly property var extensions: [...root.formats.still, ...root.formats.motion, ...root.formats.video, ...root.formats.audio]

    function kindOf(path: string): string {
        return Paths.kindOf(path, root.formats);
    }

    function movesOf(path: string): bool {
        const k = root.kindOf(path);
        return k === "motion" || k === "video";
    }

    readonly property string here: Hypr.focusedScreen

    readonly property string kind: root.kindOf(root.currentOn(root.here))
    readonly property bool moves: root.movesOf(root.currentOn(root.here))

    property var frozen: ({})

    function isFrozen(path: string): bool {
        return root.frozen[path] === true;
    }

    property var shapes: ({})

    function aspectOf(path: string): real {
        const shape = root.shapes[path];
        return shape ? shape.width / shape.height : 0;
    }

    function sizeOf(path: string): size {
        return root.shapes[path] ?? Qt.size(0, 0);
    }

    property var colours: ({})

    readonly property string coloursCache: `${Config.cacheDir}/wallpaper-colours.json`

    function coloursOf(path: string): var {
        return root.colours[path] ?? [];
    }

    function measureColours(): void {
        if (Host.guest || !root.available.length)
            return;
        if (colourer.running) {
            colourer.again = true;
            return;
        }
        colourer.command = ["python3", Quickshell.shellPath("scripts/wallpaper-colours.py"), root.coloursCache, ...root.available];
        colourer.running = true;
    }

    Process {
        id: colourer

        property bool again: false

        onExited: if (colourer.again) {
            colourer.again = false;
            root.measureColours();
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.trim().split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab <= 0)
                        continue;
                    const groups = line.slice(tab + 1).trim();
                    out[line.slice(0, tab)] = groups ? groups.split(" ") : [];
                }
                root.colours = out;
            }
        }
    }

    function fits(path: string, screenAspect: real): bool {
        return Paths.fits(root.aspectOf(path), screenAspect, Config.values.wallpaper.fit);
    }

    function spills(path: string, screenAspect: real): bool {
        return root.kindOf(path) !== "audio" && Cover.spills(root.aspectOf(path), screenAspect);
    }

    property var aimed: null

    function focusOn(screen: string, path: string): point {
        if (root.aimed && root.aimed.screen === screen && root.aimed.path === path)
            return Qt.point(root.aimed.x, root.aimed.y);
        const kept = (Config.values.wallpaper.focus ?? {})[root.stored(path)]?.[screen];
        return Array.isArray(kept) ? Qt.point(Cover.share(kept[0]), Cover.share(kept[1])) : root.centre;
    }

    function aim(screen: string, path: string, x: real, y: real): void {
        root.aimed = {
            screen,
            path,
            x,
            y
        };
    }

    function keepAim(): void {
        const at = root.aimed;
        if (!at)
            return;
        const next = Object.assign({}, Config.values.wallpaper.focus ?? {});
        const key = root.stored(at.path);
        next[key] = Object.assign({}, next[key], {
            [at.screen]: [Math.round(at.x * 10000) / 10000, Math.round(at.y * 10000) / 10000]
        });
        Config.set("wallpaper.focus", next);
        root.aimed = null;
    }

    function fittedFor(screenAspect: real): var {
        return root.available.filter(p => root.fits(p, screenAspect));
    }

    function screenAspect(screen: string): real {
        const s = Quickshell.screens.find(m => m.name === screen);
        return s && s.height > 0 ? s.width / s.height : 0;
    }

    readonly property bool enabled: Config.values.wallpaper.enabled

    function nameOf(path: string): string {
        return path.split("/").pop();
    }

    readonly property string name: root.nameOf(root.currentOn(root.here))

    property var available: []

    property var previews: ({})
    property var previewOrigins: ({})

    function previewOn(screen: string): string {
        return root.previews[screen] ?? "";
    }

    function setPreview(screen: string, path: string): void {
        if (!screen || root.previews[screen] === path)
            return;
        const next = Object.assign({}, root.previews);
        next[screen] = path;
        root.previews = next;
    }

    function previewFrom(screen: string, path: string, x: real, y: real): void {
        if (!screen)
            return;
        const at = Object.assign({}, root.previewOrigins);
        at[screen] = Qt.point(x, y);
        root.previewOrigins = at;
        root.setPreview(screen, path);
    }

    function clearPreview(screen: string): void {
        if (!screen || !(screen in root.previews))
            return;
        const at = Object.assign({}, root.previewOrigins);
        delete at[screen];
        root.previewOrigins = at;
        const next = Object.assign({}, root.previews);
        delete next[screen];
        root.previews = next;
    }

    function shownOn(screen: string): string {
        return root.previewOn(screen) || root.currentOn(screen);
    }

    function shownNameOn(screen: string): string {
        return root.nameOf(root.shownOn(screen));
    }

    property var origins: ({})

    readonly property point centre: Qt.point(0.5, 0.5)

    function originOn(screen: string): point {
        return root.previewOrigins[screen] ?? root.origins[screen] ?? root.centre;
    }

    function edgeTowards(delta: int): point {
        return delta > 0 ? Qt.point(1, 0.5) : delta < 0 ? Qt.point(0, 0.5) : root.centre;
    }

    function setOrigin(screen: string, x: real, y: real): void {
        const next = Object.assign({}, root.origins);
        next[screen] = Qt.point(x, y);
        root.origins = next;
    }

    signal replayRequested(screen: string)

    function replayOn(screen: string, x: real, y: real): void {
        if (link.ask("replayOn", [screen, x, y], false))
            return;
        root.setOrigin(screen, x, y);
        root.replayRequested(screen);
    }

    function setOn(screen: string, path: string): void {

        const name = root.normalise(path);

        if (!screen) {
            root.setAll(name);
            return;
        }

        if (root.hasOwn(screen) || name !== root.current) {
            const next = Object.assign({}, Config.values.wallpaper.perScreen ?? {});
            next[screen] = root.stored(name);
            Config.set("wallpaper.perScreen", next);
        }

        root.clearPreview(screen);
    }

    function setAll(path: string): void {

        Config.setMany([["wallpaper.perScreen", {}], ["wallpaper.current", root.stored(root.normalise(path))]]);
        root.previewOrigins = {};
        root.previews = {};
    }

    function clearOn(screen: string): void {
        if (!root.hasOwn(screen))
            return;
        root.clearPreview(screen);
        const next = Object.assign({}, Config.values.wallpaper.perScreen);
        delete next[screen];
        Config.set("wallpaper.perScreen", next);
    }

    function set(path: string): void {
        root.setAll(path);
    }

    function setFrom(screen: string, path: string, x: real, y: real): void {
        if (Host.shell)
            link.ask("setFrom", [screen, path, x, y], true);
        root.setOrigin(screen, x, y);
        root.setOn(screen, path);
    }

    function setFromAll(path: string, x: real, y: real): void {
        if (Host.shell)
            link.ask("setFromAll", [path, x, y], true);
        const at = {};
        for (const s of Quickshell.screens)
            at[s.name] = Qt.point(x, y);
        root.origins = at;
        root.setAll(path);
    }

    function setEnabled(on: bool): void {
        Config.set("wallpaper.enabled", on);
    }

    function toggle(): void {
        root.setEnabled(!root.enabled);
    }

    function stepOn(screen: string, delta: int): void {
        if (!root.available.length)
            return;
        const edge = root.edgeTowards(delta);
        root.setOrigin(screen, edge.x, edge.y);
        const i = root.available.indexOf(root.currentOn(screen));

        const next = i < 0 ? 0 : (i + delta + root.available.length) % root.available.length;
        root.setOn(screen, root.available[next]);
    }

    function stepAll(delta: int): void {
        if (!root.available.length)
            return;

        const edge = {};
        for (const s of Quickshell.screens)
            edge[s.name] = root.edgeTowards(delta);
        root.origins = edge;
        const i = root.available.indexOf(root.current);
        const next = i < 0 ? 0 : (i + delta + root.available.length) % root.available.length;
        root.setAll(root.available[next]);
    }

    property var posters: ({})

    function poster(path: string): string {
        return root.posters[path] ?? "";
    }

    function faceOf(path: string): string {
        const k = root.kindOf(path);
        if (k === "audio")
            return "";
        return k === "video" ? root.poster(path) : path;
    }

    readonly property string posterDir: `${Config.cacheDir}/posters`

    property var palette: []

    readonly property bool wantsPalette: Config.values.themeFromWallpaper

    function measure(): void {
        const face = root.wantsPalette ? root.faceOf(root.currentOn(root.here)) : "";
        if (!face) {
            root.palette = [];
            return;
        }

        paletter.command = ["python3", Quickshell.shellPath("scripts/palette.py"), face];
        paletter.running = true;
    }

    onWantsPaletteChanged: settle.restart()
    onCurrentChanged: settle.restart()
    onPerScreenChanged: settle.restart()
    onHereChanged: settle.restart()
    onPostersChanged: settle.restart()

    Timer {
        id: settle

        interval: 250
        onTriggered: root.measure()
    }

    Process {
        id: paletter

        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.trim().split("\n")) {
                    const bits = line.trim().split(/\s+/);
                    if (bits.length === 2 && bits[0].startsWith("#"))
                        out.push({
                            colour: bits[0],
                            share: parseFloat(bits[1])
                        });
                }
                root.palette = out;
            }
        }
    }

    readonly property string libraryCache: `${Config.cacheDir}/wallpaper-library.json`

    function refresh(): void {
        if (!Config.ready || !root.dir)
            return;

        const cmd = ["python3", Quickshell.shellPath("scripts/wallpaper-library.py"), root.libraryCache, root.posterDir, root.dir, root.extensions.join(","), root.formats.video.join(","), root.fallback];

        if (lister.running) {
            if (JSON.stringify(lister.command) === JSON.stringify(cmd))
                return;
            lister.running = false;
        }

        lister.listening = false;
        lister.found = [];
        lister.shapes = {};
        lister.posters = {};
        lister.frozen = {};
        lister.command = cmd;
        lister.running = true;
    }

    Component.onCompleted: refresh()

    onDirChanged: refresh()

    Connections {
        target: Config

        function onReadyChanged(): void {
            root.refresh();
        }
    }

    function hear(line: string): void {
        const heard = Library.read(line);
        if (!heard)
            return;
        if (heard.kind === "begin") {
            lister.listening = heard.path === lister.command[4];
            return;
        }
        if (!lister.listening)
            return;
        if (heard.kind === "file") {
            lister.found.push(heard.path);
        } else if (heard.kind === "listed") {
            root.list(lister.found, heard.changed);
            lister.found = [];
        } else if (heard.kind === "shape") {
            lister.shapes[heard.path] = heard.width > 0 ? Qt.size(heard.width, heard.height) : null;
            publish.start();
        } else if (heard.kind === "poster") {
            lister.posters[heard.path] = heard.poster || null;
            publish.start();
        } else if (heard.kind === "frozen") {
            lister.frozen[heard.path] = heard.frozen || null;
            publish.start();
        } else if (heard.kind === "done") {
            root.publishMeasures();
        }
    }

    function list(found: var, changed: bool): void {
        const scanned = found.filter(p => p !== root.fallback);
        if (!scanned.length)
            console.info(`Wallpaper: nothing usable in ${root.dir}, so only the shipped picture is offered`);
        const next = [...scanned, root.fallback];
        const seen = Paths.reread({
            want: root.configured,
            verified: root.verified,
            missing: root.missing,
            available: root.available
        }, root.dir, next);
        root.verified = seen.verified;
        root.missing = seen.missing;
        if (JSON.stringify(next) !== JSON.stringify(root.available))
            root.available = next;
        if (seen.recheck)
            stillThere.check(seen.recheck);
        root.measured(Library.kept(root.shapes, next), Library.kept(root.posters, next), Library.kept(root.frozen, next));
        if (changed || !Object.keys(root.colours).length)
            root.measureColours();
        root.reconcile();
        root.warmTransitions();
    }

    readonly property string transitions: Quickshell.shellPath("scripts/wallpaper-transition.py")
    readonly property bool pixels: Config.values.wallpaper.transition === "pixels"

    onPixelsChanged: root.warmTransitions()

    function warmTransitions(): void {
        if (Host.guest || !root.pixels || !root.available.length || warmer.running)
            return;
        const sizes = Quickshell.screens.map(s => `${Math.round(s.width * s.devicePixelRatio)}x${Math.round(s.height * s.devicePixelRatio)}`).filter((size, i, all) => all.indexOf(size) === i);
        const stills = root.available.filter(p => root.kindOf(p) === "still");
        warmer.exec(["python3", root.transitions, "warm", sizes.join(","), ...stills]);
    }

    Process {
        id: warmer
    }

    property string cutout: ""

    function installCutout(): void {
        if (installer.running || link.ask("installCutout", [], true))
            return;
        root.cutout = "installing";
        installer.exec(["python3", root.transitions, "install"]);
    }

    Process {
        id: cutoutProbe

        running: !Host.guest
        command: ["python3", root.transitions, "status"]

        stdout: StdioCollector {
            onStreamFinished: if (root.cutout === "")
                root.cutout = text.trim()
        }
    }

    Process {
        id: installer

        onExited: code => {
            root.cutout = code === 0 ? "installed" : "failed";
            if (code === 0)
                root.warmTransitions();
        }
    }

    function measured(shapes: var, posters: var, frozen: var): void {
        if (shapes !== root.shapes)
            root.shapes = shapes;
        if (posters !== root.posters)
            root.posters = posters;
        if (frozen !== root.frozen)
            root.frozen = frozen;
    }

    function publishMeasures(): void {
        publish.stop();
        root.measured(Library.merged(root.shapes, lister.shapes), Library.merged(root.posters, lister.posters), Library.merged(root.frozen, lister.frozen));
        lister.shapes = {};
        lister.posters = {};
        lister.frozen = {};
    }

    Timer {
        id: publish

        interval: 200
        onTriggered: root.publishMeasures()
    }

    Process {
        id: lister

        property bool listening: false
        property var found: []
        property var shapes: ({})
        property var posters: ({})
        property var frozen: ({})

        stdout: SplitParser {
            onRead: line => root.hear(line)
        }

        onExited: root.publishMeasures()
    }

    property var asked: ({})

    function reconcile(): void {

        if (!root.available.length || resolver.running)
            return;

        const per = Config.values.wallpaper.perScreen ?? {};
        const wanted = [root.expand(Config.values.wallpaper.current), ...Object.keys(per).map(s => root.expand(per[s]))];

        const strange = Paths.strangeOf(wanted, root.available, root.aliases, root.asked);
        if (!strange.length)
            return;

        const seen = Object.assign({}, root.asked);
        for (const p of strange)
            seen[p] = true;
        root.asked = seen;

        resolver.strange = strange;
        resolver.listed = root.available;
        resolver.command = ["realpath", "-m", "--", ...strange, ...root.available];
        resolver.running = true;
    }

    Connections {
        target: Config.values

        function onWallpaperChanged(): void {
            root.reconcile();
        }
    }

    Process {
        id: resolver

        property var strange: []
        property var listed: []

        stdout: StdioCollector {
            onStreamFinished: {
                const found = Paths.resolved(resolver.strange, resolver.listed, text);
                if (!found) {
                    console.warn(`Wallpaper: could not match ${resolver.strange.length} configured wallpaper(s) against ${root.dir}`);
                    return;
                }
                root.aliases = Object.assign({}, root.aliases, found);

                const pairs = Paths.repairs(resolver.strange, root.aliases, Config.values.wallpaper.current, Config.values.wallpaper.perScreen ?? {}, Quickshell.env("HOME"), root.shipped);
                if (pairs.length && !Host.guest)
                    Config.setMany(pairs);
            }
        }
    }
}
