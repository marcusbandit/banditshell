pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "configuration.js" as Configuration

Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`}/banditshell`
    readonly property string path: `${dir}/config.json`

    readonly property string stateDir: `${Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`}/banditshell`
    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || `${Quickshell.env("HOME")}/.cache`}/banditshell`

    readonly property var defaults: ({

            theme: "slate",

            themeFromWallpaper: false,

            font: {
                family: "Monocraft",

                icon: "Material Symbols Rounded",

                brand: "Symbols Nerd Font",

                iconScale: 1.1,

                base: 9,
                scale: [2, 3, 4]
            },

            material: {

                surfaceAlpha: 0.88,

                surfaceHue: 0,

                rim: 0.24,

                label: [0.92, 0.58, 0.45, 0.16],

                lightLabel: [0.92, 0.7, 0.6, 0.2],

                fill: [0.07, 0.145, 0.18],

                separator: 0.1,

                accentFill: 0.2,

                accentDull: 0.65
            },

            compositor: {
                follow: true,

                pushBorders: true,

                scrollingGapsDeclined: false,

                scrollingGapsFix: {}
            },

            rounding: {

                base: 15,

                scale: [0.6, 1.0, 1.6],

                power: 5.0
            },
            padding: {

                base: 4,
                scale: [2, 3, 4, 6, 8]
            },
            button: {

                heights: [32, 40, 56, 96, 136],
                padX: [12, 16, 24, 48, 64],
                iconSizes: [20, 20, 24, 32, 40],
                iconGaps: [4, 8, 8, 12, 16]
            },
            anim: {
                base: 220,
                scale: [0.68, 1.0, 1.45],

                trackSpeed: 14,

                travelSpeed: 22,

                workspaceSlide: 200,

                revealSpeed: 18,

                railSpeed: 7,

                resizeSpeed: 14,

                scrollSpeed: 15,

                grace: 180,

                dwell: 250,

                tooltip: 450,

                longPress: 480,

                settle: 250
            },

            colour: {

                mode: "dark",

                oled: false,

                surface: 3,

                accent: "mid",

                hues: "panels",

                lightTheme: "",

                darkTheme: ""
            },

            edge: {

                border: 10,

                bare: false,

                roundOuter: true,
                outerExtra: 0,

                fullscreen: true,

                outerColour: "#000000",

                reserveInHyprland: true
            },

            sidebar: {

                width: 52,

                style: "rail",

                railWidth: 22,

                glance: "rail",

                enabled: true,

                update: "new",

                perScreen: {},

                flareTier: 2,
                workspaces: {

                    style: "plates",

                    iconMode: "colour",

                    iconScale: 1.25,

                    specials: [],

                    rack: true,

                    persistent: 5,

                    slot: 32,

                    gap: 12,

                    windowPitch: 1.0,

                    emptyReach: 0.28,

                    busyReach: 0.62,

                    hover: 0.09,

                    mapBar: 5,
                    mapGap: 3,

                    block: 9,
                    blockGap: 3
                },
                clock: {
                    style: "one line",
                    size: "small",
                    wideStyle: "stacked",
                    wideSize: "large",
                    date: "day and month"
                },

                status: {
                    slot: 29,
                    gap: 4,

                    sound: true,
                    network: true,
                    bluetooth: true,
                    battery: true,
                    brightness: false
                },

                tray: {
                    enabled: true,

                    slot: 29,
                    gap: 4,

                    iconScale: 1.0,

                    max: 8
                }
            },

            obs: {

                host: "",

                port: 0,

                password: ""
            },

            stream: {

                enabled: false,

                screen: "",

                height: 400
            },

            wallpaper: {

                enabled: true,

                dir: `${UserFolders.picturesAtStart}/Wallpapers`,

                fit: 1.25,

                current: "",

                perScreen: {},

                focus: {},

                animate: true,

                reveal: 900,

                transition: "pixels",

                audio: false
            },

            sourceEdits: {
                acknowledged: false,
            },

            polkit: {
                agent: true
            },

            blob: {

                melt: 34,

                feather: 1.0
            },

            picker: {
                dir: `${UserFolders.picturesAtStart}/Screenshots`,

                editor: "swappy -f",
                outline: 2
            },

            apps: {
                icons: ({})
            },

            launcher: {
                width: 840,

                screen: "",

                escape: "back",

                iconSize: 36,

                halfLifeDays: 14,

                concept: "list",

                list: {
                    pinned: true,

                    recents: false,

                    searchAt: 0.4
                },

                webSearch: "https://duckduckgo.com/?q=%s",

                fallbacks: {
                    web: true,
                    youtube: false,
                    wikipedia: false,
                    maps: false,
                    terminal: false
                },

                contents: true,
                ignoredFiles: false,

                aliases: ({}),

                hotkeys: ({}),

                plugins: {
                    off: [],

                    commandsOff: [],

                    values: ({}),

                    rank: "first"
                },

                hiddenFiles: ".config",

                windowPresets: [],

                animatePreview: true,

                currency: "DKK",

                ai: {
                    enabled: true,

                    backend: "ollama",
                    model: "",
                    webSearch: false,

                    ollamaAddress: "http://localhost:11434",
                    openaiAddress: "https://api.openai.com/v1"
                },

                latest: {
                    screenshotFolders: ""
                },

                online: {
                    translate: true,
                    translateTo: "",
                    weather: true,
                    define: true,
                    packages: true,
                    github: true,
                    browser: true,
                    speedtest: true,
                    videos: true
                },

                systemControls: {
                    brightness: true,
                    lowestBrightness: 5,
                    wifi: true,
                    vpn: true,
                    recording: true,
                    recordingFolder: ""
                },

                hidden: ({}),

                starred: ({}),

                folders: ({}),

                shell: {
                    keys: true,
                    tray: true,
                    workspaces: true,
                    actions: true,
                    recent: true
                },

                devOps: {
                    ssh: true,
                    ports: true,
                    services: true,
                    containers: true,
                    phone: true
                },

                powerTools: {
                    scriptsFolder: "",

                    projectFolders: "~/Projects",
                    projectDepth: 2,
                    projectSkip: "_archive",

                    noteFolders: "~/Obsidian",
                    noteVault: "",
                    noteSkip: "",
                    quickNoteFolder: "",

                    focusMinutes: 25,
                    breakMinutes: 5,
                    longBreakMinutes: 15,
                    roundsBeforeLongBreak: 4,

                    colourHistory: 12
                },

                utilities: {
                    passwordLength: 20,
                    reminderHour: 9
                },

                alphabet: {
                    width: 760,

                    icon: 48,

                    rail: 44,

                    favourites: 7,

                    bow: 340,
                    bowSpread: 9,

                    badge: 72,

                    moveDelay: 80
                },

                claimMs: 15000,

                opening: {

                    graceMs: 220,

                    assumeMs: 2500,

                    learn: 0.4,

                    giveUpMs: 20000,
                    giveUpFactor: 4,

                    landedMs: 700,
                    lostMs: 5000
                },

                dictateToAsk: false,

                typing: {
                    skinTone: "none",

                    clipboard: false,

                    notifications: false,

                    snippets: [],

                    quicklinks: [
                        {
                            name: "YouTube",
                            keyword: "yt",
                            url: "https://www.youtube.com/results?search_query={query}"
                        },
                        {
                            name: "GitHub",
                            keyword: "gh",
                            url: "https://github.com/search?q={query}"
                        },
                        {
                            name: "Maps",
                            keyword: "maps",
                            url: "https://www.openstreetmap.org/search?query={query}"
                        },
                        {
                            name: "Wikipedia",
                            keyword: "wiki",
                            url: "https://en.wikipedia.org/w/index.php?search={query}"
                        },
                        {
                            name: "AUR",
                            keyword: "aur",
                            url: "https://aur.archlinux.org/packages?K={query}"
                        },
                        {
                            name: "Arch Wiki",
                            keyword: "arch",
                            url: "https://wiki.archlinux.org/index.php?search={query}"
                        }
                    ]
                }
            },

            clipboard: {

                width: 980,

                previewLines: 4,

                iconScale: 1.4,

                record: true,

                maxEntries: 400,

                keepDays: 0,

                ignoreApps: "keepassxc, 1password, bitwarden, org.gnome.seahorse.application",

                enterAction: "paste",

                maxText: 1048576,
                maxBlob: 33554432,

                importClipse: true
            },

            calendar: {

                rightGoesForward: true
            },

            clock: {

                snoozeMinutes: 9,

                ringMinutes: 15,

                catchUpMinutes: 60,

                timerMax: 8,
                alarmMax: 8,

                cloud: ["claude", "-p"],

                cloudSeconds: 120,
                cloudReplyChars: 240
            },

            usage: {

                capHours: 10,
                greyAtCap: false,
                breaks: false,
                breakEvery: 50
            },

            idle: {
                lock: 0,
                screensOff: 0,
                sleep: 0
            },

            startup: {
                runAutostart: false
            },

            battery: {

                holdCharge: true,

                holdAt: 80,

                warnAt: 15,

                nearlyEmpty: "nothing"
            },

            power: {

                lid: {

                    onBattery: "suspend",

                    pluggedIn: "suspend",

                    docked: "nothing"
                }
            },

            notifications: {

                timeout: 5000,

                maxPopups: 4,

                maxHistory: 50,

                width: 400,

                badge: 40,

                cornerZone: 120,

                placement: "island",

                quiet: false,

                quietUntil: 0,

                letAlarms: true,

                criticalThrough: true,

                nightly: false,

                nightFrom: "22:00",

                nightTo: "07:30",

                rules: {}
            },

            sound: {

                alerts: false,

                alertSet: "soft",

                alertVolume: 0.5
            },

            island: {

                width: 440,

                listHeight: 60,

                glanceSeconds: 6,

                downloads: true,

                nowPlaying: true,

                levels: true,

                moments: {

                    screenshot: true,

                    privacy: true,

                    copied: true,

                    bluetooth: true,

                    wifi: true
                }
            },

            weather: {

                show: true,

                location: "",

                units: "metric",

                minutes: 30
            },

            agentLimits: {
                claude: true,
                antigravity: true,
                codex: false,
                minutes: 2,
                antigravityMinutes: 15
            },

            widgets: {

                enabled: true,

                shown: "always",

                clock: true,
                media: true,
                weather: true,
                system: true,
                limits: true,
                buildQueue: true,
                buildQueueUrl: "",
                actionRuns: true,
                reminders: true,
                actionRepos: [],
                edit: {
                    claudeProvider: "claudeAgent",
                    claudeModel: "opus",
                    claudeEffort: "medium",
                    geminiProvider: "antigravity",
                    geminiModel: "gemini-4-neon",
                    geminiEffort: "medium"
                }
            },

            packages: {

                interval: 360,

                upgrade: "sudo pacman -Syu"
            },

            media: {

                stroke: 4,

                wheelSeek: 5,

                panelWidth: 560,

                seekSmall: 5,
                seekLarge: 30,

                lyrics: true,
                lyricsLead: 0.15
            },

            audio: {
                speakers: "",
                headphones: ""
            },

            quick: {

                order: ["network", "bluetooth", "sound", "power", "quiet", "awake", "microphone", "dark", "record", "vpn", "volume", "brightness", "nightlight"],

                hidden: [],

                sliders: "bottom",

                edge: true
            },

            arc: {
                enabled: false,

                sounds: true,

                size: 1.5
            },

            volume: {
                step: 0.05,

                boost: true
            },

            screen: {

                warmth: 3000,

                level: 100,

                warmest: 2000,

                neutral: 6500,

                linger: 1800,

                grabFraction: 0.3,

                sliderWidth: 180,

                valueWidth: 52,

                schedule: "off",

                warmFrom: "21:00",
                warmTo: "07:00",

                easeMinutes: 5
            },

            access: {

                lessMotion: false,

                largerText: false,

                moreContrast: false,

                largerBase: 11,

                contrastLabel: [0.96, 0.8, 0.68, 0.24],

                stillMs: 1
            },

            region: {

                clock24: true,

                dateFormat: "words",

                firstDay: "locale",

                weekNumbers: false,

                autoZone: false
            },

            network: {

                checkForInternet: true,

                keepListFresh: false,

                portalUri: ""
            },

            session: {

                button: 72,

                iconScale: 1.7
            },

            settings: {

                width: 1280,
                height: 820,

                rail: 288,

                railRow: 36,

                gutter: 32,

                pane: 400
            },

            files: {

                width: 1200,
                height: 760,

                tile: 96,

                zoom: 1.0,

                sidebar: 200,

                preview: 420,

                thumbnail: 256,

                textMax: 2000000,

                hidden: false,

                markdown: "rendered",

                view: "icons",

                sort: "name",

                reversed: false,

                search: "folder",

                searchEverywhere: false,

                searchView: "list",

                terminal: {

                    font: "CaskaydiaCove Nerd Font Mono",

                    rows: 16,

                    scrollback: 5000,

                    palette: ["#282c34", "#e06c75", "#98c379", "#e5c07b", "#61afef", "#c678dd", "#56b6c2", "#abb2bf", "#5c6370", "#ef7681", "#a6d189", "#efcb8b", "#74bdff", "#d68fe8", "#66c4d0", "#d7dae0"]
                },

                keys: {
                    "Ctrl+J": "terminal",
                    "Ctrl+1": "focus:grid",
                    "Ctrl+2": "focus:preview",
                    "Ctrl+3": "focus:terminal",
                    "Ctrl+4": "preview",
                    "Ctrl+5": "hidden",

                    "Ctrl+B": "sidebar",

                    "Ctrl+,": "settings",
                    "Alt+Left": "back",
                    "Alt+Right": "forward",
                    "Alt+Up": "parent",
                    "Alt+Home": "home"
                },

                grid: {
                    "h": "left",
                    "j": "down",
                    "k": "up",
                    "l": "right",
                    "g": "first",
                    "G": "last",
                    "/": "search",
                    "Ctrl+F": "search",
                    " ": "preview",
                    ".": "hidden",
                    "Ctrl+H": "hidden",
                    "v": "view",
                    "Ctrl+=": "zoomin",
                    "Ctrl++": "zoomin",
                    "Ctrl+-": "zoomout",
                    "Ctrl+0": "zoomreset",
                    "y": "copypath",
                    "-": "parent",

                    "Ctrl+A": "all",
                    "Ctrl+C": "copy",
                    "Ctrl+X": "cut",
                    "Ctrl+V": "paste",
                    "Ctrl+N": "newfolder",
                    "Ctrl+Shift+N": "newfile",
                    "Ctrl+L": "path",
                    "Ctrl+I": "properties",
                    "F2": "rename",
                    "F5": "refresh",
                    "Delete": "trash",
                    "Shift+Delete": "destroy",
                    "Ctrl+Z": "undo"
                }
            },

            corner: {

                iconScale: 1.6
            },

            cheatsheet: {

                board: false,

                keyboard: "",

                keymap: "",

                shape: "iso",

                blocked: {}
            },

            tablet: {

                autoKeyboard: true,

                repeat: true,

                docked: true,

                height: 0.38,

                seam: 0.08,

                repeatDelay: 500,
                repeatInterval: 45
            },

            pen: {

                enabled: true,

                device: "wacom-intuos-pro-m-pen",

                pad: "Wacom Intuos Pro M Pad",

                grabPad: true,

                surface: {
                    width: 224,
                    height: 148
                },

                toggleButton: 256,

                aspectButton: 257,

                centreButton: 258,

                aspectLock: true,

                minSize: 160,

                lowerButton: "right click",

                upperButton: "middle click"
            },

            lock: {

                fieldWidth: 360,

                blur: 0.8,

                dim: 0.8,

                desaturate: 0.45,

                dotScale: 0.5,

                font: "Adwaita Sans",

                clockShare: 0.065,

                clockLayout: "row",

                verdict: 300,

                restAfter: 10,

                revealSpeed: 9,

                face: "auto",

                tab: "dots",

                power: "tab"
            },

            control: {

                minTarget: 24,

                wheelRows: 5,

                wheelNotch: 100,

                coastMs: 190,

                dragDismissFraction: 0.2,

                dragResistance: 0.5,

                dragThreshold: 6,

                pullSlack: 12,

                pullCommit: 0.25,

                pullReversal: 3,

                flickVelocity: 4,

                spring: {
                    stiffness: 320,
                    damping: 26,
                    mass: 1
                },

                pullAngleCorner: 40,

                pullAngleEdge: 60,

                pullTravel: 0.12,

                touchEdges: true,

                signalBands: 4,

                rowHeight: 42,
                sliderHeight: 6,
                toggleWidth: 34,
                toggleHeight: 18
            },

            windows: {

                edge: true,

                grab: 0,

                settle: 120,

                hold: 260,

                holdSlop: 14,

                travel: 0.18,

                fling: 0.9,

                scale: 0.4,

                plate: 0.15,

                mode: "move",

                follow: false
            },

            menu: {

                width: 400,

                minHeight: 200,

                maxHeight: 1000
            },

            cli: {

                bindsDeclined: false,

                bindsDeclinedGeneration: 0
            },

            events: {

                notificationText: false
            },

            updates: {

                channel: "stable",

                channelUpgraded: true,

                branch: "main",

                remote: "origin",

                interval: 30,

                seen: "",

                skip: "",

                coloursUpgraded: true,

                availableColour: "text",
                failedColour: "warning",
                readyColour: "accent"
            }
        })

    property var tree: defaults

    readonly property var values: {
        const keys = Object.keys(root.defaults);
        const sections = Qt.createQmlObject(`import QtQml\nQtObject {\n${keys.map(key => `property var ${key}`).join("\n")}\n}`, root, "ConfigValues");
        for (const key of keys)
            sections[key] = root.defaults[key];
        return sections;
    }

    property bool loaded: false

    property bool unreadable: false

    property string problem: ""

    property int problemLine: 0

    property int problemColumn: 0

    property string problemReason: ""

    property string brokenText: ""

    property bool everRead: false

    property bool fresh: false

    readonly property bool ready: root.loaded && root.everRead

    readonly property bool writable: root.loaded && !root.unreadable

    function problemSnippet(width: int): string {
        return root.problemLine > 0 ? Configuration.errorSnippet(root.brokenText, root.problemLine, root.problemColumn, width) : "";
    }

    property string lastWritten: ""

    property bool rewatch: false

    readonly property var opaque: ["files.keys", "files.grid", "notifications.rules"]

    readonly property var literals: ({
            "files.terminal.palette": ["theme"]
        })

    function get(key: string): var {
        const dot = key.indexOf(".");
        const top = dot < 0 ? key : key.slice(0, dot);
        if (!Object.prototype.hasOwnProperty.call(root.defaults, top))
            return undefined;
        const section = root.values[top];
        return dot < 0 ? section : Configuration.lookup(section, key.slice(dot + 1));
    }

    function set(key: string, value: var): void {
        root.setMany([[key, value]]);
    }

    function upgrade(values: var): var {
        return Configuration.upgrade(values, root.keepsChannel());
    }

    function keepsChannel(): bool {
        return keepChannel.text().trim() !== "";
    }

    function upgradeValue(key: string, value: var): var {
        return Configuration.upgradeValue(key, value);
    }

    function accepts(key: string, value: var): bool {
        return !Configuration.assign(root.tree, [[key, value]], root.literals).refused;
    }

    function setMany(pairs: var): void {
        const result = Configuration.assign(root.tree, pairs, root.literals);
        if (result.refused)
            return console.warn(`Config: no such setting "${result.refused}"`);

        const keys = pairs.map(pair => pair[0]).join(", ");
        const decision = Configuration.saveDecision(root.loaded, root.unreadable);
        if (decision === "drop")
            return console.warn(`Config: dropped ${keys}, because ${root.path} has not been read yet`);

        if (!result.changed.length)
            return;
        root.adopt(result.values);
        root.unsaved = root.unsaved.concat(pairs);

        if (decision === "hold")
            return console.warn(`Config: ${keys} not saved, because ${root.path} could not be read and is left untouched`);
        root.saveSoon();
    }

    function untold(): var {
        return Configuration.newest(root.unsaved);
    }

    function preview(pairs: var): void {
        const result = Configuration.assign(root.tree, pairs, root.literals);
        if (root.loaded && !result.refused && result.changed.length)
            root.adopt(result.values);
    }

    function reread(): void {
        if (root.saving)
            return;
        root.lastWritten = "";
        file.reload();
    }

    function adopt(next: var): void {
        const before = root.tree;
        root.tree = next;
        for (const key of Object.keys(next))
            if (next[key] !== before[key])
                root.values[key] = next[key];
    }

    readonly property bool guest: Quickshell.env("BANDITSHELL_APP") === "settings"

    property bool writing: false

    readonly property bool saving: saver.running || root.writing

    property var written: []

    property double writtenAt: 0

    property double unsavedSince: 0
    property var unsaved: []

    function saveSoon(): void {
        const now = Date.now();
        if (!saver.running)
            root.unsavedSince = now;
        saver.interval = Configuration.saveDelay(root.unsavedSince, now, 300, 2000);
        saver.restart();
    }

    function flush(): bool {
        if (!saver.running)
            return false;
        saver.stop();
        file.blockWrites = true;
        root.save();
        file.blockWrites = false;
        return root.writable;
    }

    function save(): void {
        if (Configuration.saveDecision(root.loaded, root.unreadable) !== "write")
            return;
        current.path = "";
        current.path = root.path;
        const plan = Configuration.savePlan(current.text(), root.tree, root.unsaved, root.defaults, root.keepsChannel(), root.opaque, root.literals);
        if (!plan)
            return console.warn(`Config: ${root.path} is not valid, so nothing is saved over it`);
        root.unsaved = [];
        root.written = plan.written;
        root.writtenAt = Date.now();
        root.adopt(Configuration.reuse(root.tree, plan.values));
        root.lastWritten = JSON.stringify(root.tree, null, 4) + "\n";
        root.writing = true;
        file.setText(root.lastWritten);
    }

    Timer {
        id: saver

        onTriggered: root.save()
    }

    Component.onDestruction: root.flush()

    FileView {
        id: keepChannel

        path: `${root.stateDir}/keep-channel`
        blockLoading: true
        watchChanges: false
        printErrors: false
    }

    FileView {
        id: current

        blockLoading: true
        preload: false
        printErrors: false
    }

    FileView {
        id: file

        path: root.path
        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        onLoaded: {
            const raw = text();
            if (Configuration.echoes(root.loaded, root.unreadable, raw, root.lastWritten))
                return;

            const kept = root.loaded ? "the values it had" : "the defaults";
            const got = Configuration.readText(raw, {
                values: root.tree
            }, root.defaults, root.keepsChannel(), root.opaque, root.literals);
            root.problem = got.problem;
            root.problemLine = got.at?.line ?? 0;
            root.problemColumn = got.at?.column ?? 0;
            root.problemReason = got.at?.reason ?? "";
            root.brokenText = got.at ? raw : "";
            root.lastWritten = "";
            const lost = Date.now() - root.writtenAt < 500 && !got.unreadable ? Configuration.lostPairs(got.values, root.written) : [];
            root.written = [];
            if (lost.length) {
                root.unsaved = lost.concat(root.unsaved);
                root.saveSoon();
            }
            root.unreadable = got.unreadable;
            const next = saver.running ? Configuration.reapply(got.values, root.unsaved, root.literals) : got.values;
            if (next !== root.tree)
                root.adopt(Configuration.reuse(root.tree, next));
            root.loaded = got.loaded;
            root.unsaved = Configuration.unsavedAfterRead(got.unreadable, saver.running, root.unsaved);
            if (!got.unreadable)
                root.everRead = true;

            if (got.unreadable)
                return console.warn(`Config: ${root.path} is not valid (${got.problem}), so it is left untouched and the shell runs on ${kept} until it is fixed.`);

            if (got.save && !root.guest) {
                console.log("Config: schema changed, updating config.json (your values are kept).");
                Qt.callLater(root.save);
            }
        }

        onLoadFailed: err => {
            const kept = root.loaded ? "the values it had" : "the defaults";
            const got = Configuration.readFailed(err === FileViewError.FileNotFound);
            root.problem = got.unreadable ? FileViewError.toString(err) : "";
            root.problemLine = 0;
            root.problemColumn = 0;
            root.problemReason = "";
            root.brokenText = "";
            root.unreadable = got.unreadable;
            root.fresh = got.fresh;
            root.loaded = got.loaded;
            if (!got.unreadable)
                root.everRead = true;

            if (got.unreadable)
                console.warn(`Config: could not read ${root.path} (${FileViewError.toString(err)}), so it is left untouched and the shell runs on ${kept}.`);

            if (got.save && !root.guest) {
                root.rewatch = true;
                Qt.callLater(root.save);
            }
        }

        onSaveFailed: root.writing = false

        onSaved: {
            root.writing = false;
            if (!root.rewatch)
                return;
            root.rewatch = false;
            reload();
        }
    }
}
