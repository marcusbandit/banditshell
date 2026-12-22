pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import "workspace-span.js" as WorkspaceSpan
import "workspace-key.js" as WorkspaceKey
import "window-moves.js" as Moves

Singleton {
    id: root

    readonly property int activeId: {
        const focused = Hyprland.focusedWorkspace?.id ?? 1;
        if (focused > 0)
            return focused;
        return Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1;
    }

    readonly property int persistent: Config.values.sidebar.workspaces.persistent

    readonly property var bands: HyprConfig.hostBands

    function bandFor(screen: string): int {
        const b = root.bands.find(x => x.monitor === screen && !x.invalid);
        if (b)
            return b.first;
        let last = 0;
        for (const b of root.bands)
            if (!b.invalid)
                last = Math.max(last, b.last);
        return last + 1;
    }

    function countFor(screen: string): int {
        const band = root.bands.find(x => x.monitor === screen && !x.invalid);
        const busy = [];
        for (const id in root.clients)
            if (root.clients[id].length > 0)
                busy.push(Number(id));
        return WorkspaceSpan.span(root.persistent, root.bandFor(screen), band ? band.last : Infinity, busy, root.activeOn(screen));
    }

    readonly property var activeByMonitor: {
        const out = {};
        for (const mon of Hyprland.monitors.values) {
            const live = mon.activeWorkspace?.id ?? 0;
            out[mon.name] = live > 0 ? live : (mon.lastIpcObject?.activeWorkspace?.id ?? 0);
        }
        return out;
    }

    function activeOn(screen: string): int {
        return root.activeByMonitor[screen] || root.bandFor(screen);
    }

    readonly property bool settled: HyprConfig.ready && Config.ready

    onSettledChanged: root.home()

    readonly property int known: Hyprland.workspaces.values.length

    PersistentProperties {
        id: kept

        reloadableId: "hypr-home"

        property bool homed: Host.guest || !!Quickshell.env("BANDITSHELL_PREVIEW")
    }

    onKnownChanged: root.home()
    onParserKnownChanged: root.home()
    Component.onCompleted: root.home()

    function home(): void {
        if (kept.homed || root.known === 0 || !root.parserKnown || !root.settled)
            return;
        kept.homed = true;
        const band = root.bandFor(root.focusedScreen);
        if (root.activeId < band || root.activeId >= band + root.countFor(root.focusedScreen))
            root.switchTo(band);
    }

    function workspaceOf(client: var): var {
        const live = {
            id: client?.workspace?.id,
            name: client?.workspace?.name
        };
        return WorkspaceKey.keyOf(live) !== "" ? live : (client?.lastIpcObject?.workspace ?? live);
    }

    function keyOf(client: var): string {
        return WorkspaceKey.keyOf(root.workspaceOf(client));
    }

    readonly property var clients: {
        const out = {};
        for (const c of Hyprland.toplevels.values) {
            const id = root.keyOf(c);
            if (id !== "") {
                if (!out[id])
                    out[id] = [];
                out[id].push(c);
            }
        }
        for (const id in out)
            out[id].sort((a, b) => {
                const x = a.lastIpcObject?.at ?? [0, 0];
                const y = b.lastIpcObject?.at ?? [0, 0];
                return (x[0] - y[0]) || (x[1] - y[1]);
            });
        return out;
    }

    function clientsIn(id: var): var {
        return root.clients[id] ?? [];
    }

    function resync(): void {
        Hyprland.refreshToplevels();
    }

    readonly property var specials: {
        const names = WorkspaceKey.specialNames(Hyprland.workspaces.values.map(ws => ws.lastIpcObject?.name ? ws.lastIpcObject : ({
                    id: ws.id,
                    name: ws.name
                })), Hyprland.toplevels.values.map(c => ({
                    workspace: root.workspaceOf(c)
                })), Hyprland.monitors.values.map(m => m.lastIpcObject));
        return names.map(name => ({
                    name,
                    label: name.startsWith("special:") ? name.slice(8) : name,
                    windows: root.clients[name] ?? []
                }));
    }

    readonly property var specialDeck: {
        if (!Config.values.sidebar.workspaces.rack)
            return [];
        const want = Config.values.sidebar.workspaces.specials;
        const live = root.specials;
        const out = [];
        for (const name of want)
            out.push(live.find(s => s.label === name) ?? ({
                        name: `special:${name}`,
                        label: name,
                        windows: []
                    }));
        for (const s of live.slice().sort((a, b) => a.label.localeCompare(b.label)))
            if (want.indexOf(s.label) < 0)
                out.push(s);
        return out;
    }

    property var specialByMonitor: ({})

    function specialOn(screen: string): string {
        return root.specialByMonitor[screen] ?? "";
    }

    function noteSpecial(monitor: string, name: string): void {
        const next = Object.assign({}, root.specialByMonitor);
        next[monitor] = name;
        root.specialByMonitor = next;
    }

    Process {
        running: true
        command: ["hyprctl", "-j", "monitors"]

        stdout: StdioCollector {
            onStreamFinished: {
                let mons = [];
                try {
                    mons = JSON.parse(text);
                } catch (e) {}
                const next = Object.assign({}, root.specialByMonitor);
                for (const m of mons)
                    if (m.name && !(m.name in next))
                        next[m.name] = m.specialWorkspace?.name ?? "";
                root.specialByMonitor = next;
            }
        }
    }

    function send(lua: string, legacy: string): void {
        Hyprland.dispatch(root.lua ? lua : legacy);
    }

    property bool lua: false

    property bool parserKnown: false

    Process {
        running: true
        command: ["hyprctl", "dispatch", "hl.dsp.no_op()"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.lua = text.trim() === "ok";
                root.parserKnown = true;
            }
        }
    }

    function windowRule(title: string, rules: var): void {
        if (!Compositor.isHyprland || !root.parserKnown)
            return;
        const match = `^(${title})$`;
        if (root.lua)
            Quickshell.execDetached(["hyprctl", "eval", `hl.window_rule({ name = "${title}", match = { title = "${match}" }, ${rules.map(r => r.lua).join(", ")} })`]);
        else
            Quickshell.execDetached(["hyprctl", "--batch", rules.map(r => `keyword windowrule ${r.legacy}, match:title ${match}`).join(" ; ")]);
    }

    function toggleSpecial(name: string): void {
        const bare = name.startsWith("special:") ? name.slice(8) : name;
        root.send(`hl.dsp.workspace.toggle_special("${bare}")`, `togglespecialworkspace ${bare}`);
    }

    readonly property var activeClient: Hyprland.activeToplevel

    function windowAddress(raw: var): string {
        const bare = String(raw ?? "").trim().toLowerCase().replace(/^0x/, "");
        return /^[0-9a-f]+$/.test(bare) ? `0x${bare}` : "";
    }

    function toplevelFor(addr: string): var {
        const want = root.windowAddress(addr);
        if (!want)
            return null;
        return Hyprland.toplevels.values.find(t => root.windowAddress(t.address) === want) ?? null;
    }

    function isFocused(client: var): bool {
        const addr = root.windowAddress(client?.lastIpcObject?.address);
        if (!addr)
            return false;
        return root.focusedAddress ? root.focusedAddress === addr : root.activeClient === client;
    }

    function classOf(client: var): string {
        const o = client?.lastIpcObject;
        return o?.class || o?.initialClass || "";
    }

    function stackClients(clients: var): var {
        const out = [];
        for (const client of clients) {
            const cls = root.classOf(client);
            const held = out.find(m => m.cls === cls);
            if (held)
                held.count++;
            else
                out.push({
                    client,
                    cls,
                    count: 1
                });
        }
        return out;
    }

    function focusClient(client: var): void {
        root.focusAddress(client?.lastIpcObject?.address ?? "");
    }

    function focusAddress(addr: string): void {
        if (addr)
            root.send(`hl.dsp.focus({ window = "address:${addr}" })`, `focuswindow address:${addr}`);
    }

    function focusOwnWindow(title: string): void {
        const own = Hyprland.toplevels.values.find(t => t.title === title && (root.classOf(t) || t.wayland?.appId) === "org.quickshell");
        root.focusAddress(root.windowAddress(own?.address));
    }

    function focusApp(id: string): void {
        const match = `class:^(${id.replace(/\./g, "[.]")})$`;
        root.send(`hl.dsp.focus({ window = "${match}" })`, `focuswindow ${match}`);
    }

    function restoreFocus(addr: string): void {
        if (addr && root.onScreen(addr))
            root.send(`(function() local p = hl.get_cursor_pos() hl.dispatch(hl.dsp.focus({ window = "address:${addr}" })) return hl.dsp.cursor.move({ x = p.x, y = p.y }) end)()`, `focuswindow address:${addr}`);
    }

    function monitorOf(addr: string): string {
        const key = root.keyOf(root.toplevelFor(addr));
        if (key === "")
            return "";
        const shown = Hyprland.monitors.values.find(mon => root.shownOn(mon).includes(key));
        return shown?.name ?? "";
    }

    function onScreen(addr: string): bool {
        return root.monitorOf(addr) !== "";
    }

    property var remembered: ({})

    function fullscreenWindow(addr: string, mode: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        const now = root.toplevelFor(w)?.lastIpcObject;
        if (now?.fullscreen)
            delete root.remembered[w];
        else if (!root.remembered[w]) {
            const saved = Moves.remembered(now);
            if (saved)
                root.remembered[w] = saved;
        }
        root.send(`hl.dsp.window.fullscreen({ mode = "${mode}", action = "toggle", window = "address:${w}" })`, `fullscreen ${mode === "maximized" ? 1 : 0}`);
    }

    function restoreWindow(addr: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        const rect = root.toplevelFor(w)?.lastIpcObject?.floating === false ? null : Moves.restoreRect(root.remembered[w]);
        delete root.remembered[w];
        if (rect) {
            root.placeWindow(w, rect);
            return;
        }
        root.tileWindow(w);
    }

    function floatWindow(addr: string): void {
        const w = root.windowAddress(addr);
        if (w)
            root.send(`hl.dsp.window.float({ action = "toggle", window = "address:${w}" })`, `togglefloating address:${w}`);
    }

    function centerWindow(addr: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        if (root.lua) {
            Hyprland.dispatch(`(function() hl.dispatch(hl.dsp.window.float({ action = "on", window = "address:${w}" })) return hl.dsp.window.center({ window = "address:${w}" }) end)()`);
            return;
        }
        Hyprland.dispatch(`setfloating address:${w}`);
        Hyprland.dispatch("centerwindow");
    }

    function placeWindow(addr: string, rect: var): void {
        const w = root.windowAddress(addr);
        if (!w || !rect)
            return;
        if (root.lua) {
            const on = `window = "address:${w}"`;
            Hyprland.dispatch(`(function() hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", ${on} })) hl.dispatch(hl.dsp.window.float({ action = "on", ${on} })) hl.dispatch(hl.dsp.window.resize({ x = ${rect.w}, y = ${rect.h}, ${on} })) return hl.dsp.window.move({ x = ${rect.x}, y = ${rect.y}, ${on} }) end)()`);
            return;
        }
        Hyprland.dispatch("fullscreenstate 0 0");
        Hyprland.dispatch(`setfloating address:${w}`);
        Hyprland.dispatch(`resizewindowpixel exact ${rect.w} ${rect.h},address:${w}`);
        Hyprland.dispatch(`movewindowpixel exact ${rect.x} ${rect.y},address:${w}`);
    }

    property var pending: null

    function withLayout(job: var): void {
        root.pending = job;
        sizer.running = false;
        sizer.running = true;
    }

    function snapWindow(addr: string, rectFor: var): void {
        const w = root.windowAddress(addr);
        if (w)
            root.withLayout((mons, clients) => {
                const client = clients.find(c => root.windowAddress(c.address) === w);
                const mon = mons.find(m => m.id === client?.monitor) ?? mons.find(m => m.focused);
                if (client && mon) {
                    const saved = Moves.remembered(client);
                    if (saved && !root.remembered[w])
                        root.remembered[w] = saved;
                    root.placeWindow(w, rectFor(mon));
                }
            });
    }

    function promoteWindow(addr: string, layout: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        if (layout === "master" || layout === "scrolling") {
            root.send(`hl.dsp.layout("${layout === "master" ? "swapwithmaster" : "promote"}")`, `layoutmsg ${layout === "master" ? "swapwithmaster" : "promote"}`);
            return;
        }
        root.withLayout((mons, clients) => {
            const self = clients.find(c => root.windowAddress(c.address) === w);
            if (!self || self.floating)
                return;
            const main = clients.filter(c => WorkspaceKey.keyOf(c.workspace) === WorkspaceKey.keyOf(self.workspace) && !c.floating && c.mapped !== false).sort((a, b) => b.size[0] * b.size[1] - a.size[0] * a.size[1])[0];
            const other = root.windowAddress(main?.address);
            if (other && other !== w)
                root.send(`hl.dsp.window.swap({ target = "address:${other}", window = "address:${w}" })`, `swapwindow address:${other}`);
        });
    }

    function swapWindow(addr: string, direction: string, layout: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        if (layout === "scrolling" && (direction === "l" || direction === "r"))
            root.send(`hl.dsp.layout("swapcol ${direction}")`, `layoutmsg swapcol ${direction}`);
        else
            root.send(`hl.dsp.window.swap({ direction = "${direction}", window = "address:${w}" })`, `swapwindow ${direction}`);
    }

    function moveWindowToward(addr: string, direction: string): void {
        const w = root.windowAddress(addr);
        if (w)
            root.send(`hl.dsp.window.move({ direction = "${direction}", window = "address:${w}" })`, `movewindow ${direction}`);
    }

    function nudgeWindow(addr: string, direction: string, step: int): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        root.withLayout((mons, clients) => {
            const client = clients.find(c => root.windowAddress(c.address) === w);
            const to = Moves.nudgeTarget(client, direction, step, mons.find(m => m.id === client?.monitor));
            if (to)
                root.send(`hl.dsp.window.move({ x = ${to.x}, y = ${to.y}, window = "address:${w}" })`, `movewindowpixel exact ${to.x} ${to.y},address:${w}`);
        });
    }

    function applyPreset(preset: var): void {
        root.withLayout((mons, clients) => {
            const mon = mons.find(m => m.focused);
            if (!mon)
                return;
            for (const step of Moves.presetPlan(preset, mon, clients)) {
                if (step.rect)
                    root.placeWindow(step.address, step.rect);
                else
                    root.tileWindow(step.address);
            }
        });
    }

    function capturePreset(name: string, layout: string, done: var): void {
        root.withLayout((mons, clients) => {
            const mon = mons.find(m => m.focused);
            if (mon)
                done(Moves.presetFrom(name, layout, mon, clients));
        });
    }

    function tileWindow(addr: string): void {
        const w = root.windowAddress(addr);
        if (!w)
            return;
        if (root.lua) {
            Hyprland.dispatch(`(function() hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", window = "address:${w}" })) return hl.dsp.window.float({ action = "off", window = "address:${w}" }) end)()`);
            return;
        }
        Hyprland.dispatch("fullscreenstate 0 0");
        Hyprland.dispatch(`settiled address:${w}`);
    }

    function focusToward(direction: string, layout: string): void {
        if (layout === "scrolling")
            root.send(`hl.dsp.layout("focus ${direction}")`, `layoutmsg focus ${direction}`);
        else
            root.send(`hl.dsp.focus({ direction = "${direction}" })`, `movefocus ${direction}`);
    }

    function focusWorkspace(which: string): void {
        root.send(`hl.dsp.focus({ workspace = "${which}" })`, `workspace ${which}`);
    }

    Process {
        id: sizer

        command: ["sh", "-c", "hyprctl -j monitors; echo @@; hyprctl -j clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                const job = root.pending;
                root.pending = null;
                const parts = text.split("@@");
                try {
                    if (job)
                        job(JSON.parse(parts[0]), JSON.parse(parts[1]));
                } catch (e) {
                    console.warn(`Hypr: could not read monitors and windows: ${e}`);
                }
            }
        }
    }

    function moveToMonitor(addr: string, which: string): void {
        const w = root.windowAddress(addr);
        if (w)
            root.send(`hl.dsp.window.move({ monitor = "${which}", window = "address:${w}" })`, `movewindow mon:${which},address:${w}`);
    }

    function moveToWorkspace(addr: string, which: string): void {
        const w = root.windowAddress(addr);
        if (w)
            root.send(`hl.dsp.window.move({ workspace = "${which}", window = "address:${w}" })`, `movetoworkspace ${which},address:${w}`);
    }

    function closeWindow(addr: string): void {
        if (addr)
            root.send(`hl.dsp.window.close({ window = "address:${addr}" })`, `closewindow address:${addr}`);
    }

    function sendToWorkspace(addr: string, target: var, follow: bool): void {
        if (!addr)
            return;

        const ws = typeof target === "number" ? `${target}` : `"${target}"`;

        if (follow) {
            root.send(`hl.dsp.window.move({ window = "address:${addr}", workspace = ${ws} })`, `movetoworkspace ${target},address:${addr}`);
            return;
        }

        root.send(`(function() local w = hl.get_active_workspace() hl.dispatch(hl.dsp.window.move({ window = "address:${addr}", workspace = ${ws} })) return hl.dsp.focus({ workspace = w }) end)()`, `movetoworkspacesilent ${target},address:${addr}`);
    }

    function swapWith(addr: string, other: string): void {
        if (!addr || !other || addr === other)
            return;

        if (!root.lua) {
            console.warn("Hypr: swapping two windows by address needs Hyprland's Lua dispatcher; the old parser's swapwindow only takes a direction.");
            return;
        }

        Hyprland.dispatch(`hl.dsp.window.swap({ window = "address:${addr}", with = "address:${other}" })`);
    }

    function walkColumn(addr: string, steps: int): void {
        if (!addr || steps === 0)
            return;

        if (!root.lua) {
            console.warn("Hypr: walking a column needs Hyprland's Lua dispatcher; the old parser cannot compose the focus around it.");
            return;
        }

        const dir = steps < 0 ? "l" : "r";
        let walk = "";
        for (let i = 0; i < Math.abs(steps); i++)
            walk += `hl.dispatch(hl.dsp.layout("swapcol ${dir}")) `;

        Hyprland.dispatch(`(function() local p = hl.get_cursor_pos() local w = hl.get_active_window() hl.dispatch(hl.dsp.focus({ window = "address:${addr}" })) ${walk}if w then hl.dispatch(hl.dsp.focus({ window = w })) end return hl.dsp.cursor.move({ x = p.x, y = p.y }) end)()`);
    }

    property var claims: []

    function claimNextWindow(): void {
        root.claims = [...root.claims, Date.now() + Config.values.launcher.claimMs];
        claim.restart();
    }

    function takeClaim(): bool {
        const live = root.claims.filter(until => until > Date.now());
        if (!live.length) {
            if (root.claims.length)
                root.claims = live;
            return false;
        }
        root.claims = live.slice(1);
        return true;
    }

    Timer {
        id: claim

        interval: Config.values.launcher.claimMs
        onTriggered: root.claims = []
    }

    property string focusedAddress: ""

    property var focusedByMonitor: ({})

    function focusedOn(screen: string): string {
        return root.focusedByMonitor[screen || root.focusedScreen] ?? "";
    }

    function noteFocus(monitor: string, addr: string): void {
        if (!monitor)
            return;
        const next = Object.assign({}, root.focusedByMonitor);
        next[monitor] = addr;
        root.focusedByMonitor = next;
    }

    function forgetFocus(addr: string): void {
        const next = {};
        let held = false;
        for (const mon in root.focusedByMonitor) {
            const was = root.focusedByMonitor[mon];
            held = held || was === addr;
            next[mon] = was === addr ? "" : was;
        }
        if (held)
            root.focusedByMonitor = next;
    }

    function shownOn(mon: var): var {
        return WorkspaceKey.shownKeys(mon.activeWorkspace?.id, mon.lastIpcObject?.specialWorkspace?.name);
    }

    function visibleOn(mon: var): string {
        return WorkspaceKey.visibleKey(mon.activeWorkspace?.id, mon.lastIpcObject?.specialWorkspace?.name);
    }

    function clientsOn(screen: var): var {
        const mon = Hyprland.monitorFor(screen);
        if (!mon)
            return [];
        const workspaceId = root.visibleOn(mon);
        const layer = o => (o?.pinned ? 4 : 0) + (o?.fullscreen ? 2 : 0) + (o?.floating ? 1 : 0);
        const recency = o => o?.focusHistoryID ?? Infinity;
        return Hyprland.toplevels.values.filter(c => root.keyOf(c) === workspaceId).sort((a, b) => layer(b.lastIpcObject) - layer(a.lastIpcObject) || recency(a.lastIpcObject) - recency(b.lastIpcObject));
    }

    function shownClientsOn(screen: var): var {
        const mon = Hyprland.monitorFor(screen);
        if (!mon)
            return [];
        const keys = root.shownOn(mon);
        return Hyprland.toplevels.values.filter(c => keys.includes(root.keyOf(c)));
    }

    readonly property var occupancy: {
        const out = {};
        for (const mon of Hyprland.monitors.values) {
            const key = root.visibleOn(mon);
            out[mon.name] = key === "" ? 0 : Hyprland.toplevels.values.filter(c => root.keyOf(c) === key).length;
        }
        return out;
    }

    function windowsOn(screen: string): int {
        return root.occupancy[screen] ?? 0;
    }

    readonly property var fullscreenByMonitor: {
        const out = {};
        for (const mon of Hyprland.monitors.values) {
            const shown = root.shownOn(mon);
            out[mon.name] = Hyprland.toplevels.values.find(c => shown.includes(root.keyOf(c)) && (c.lastIpcObject?.fullscreen & 2) !== 0) ?? null;
        }
        return out;
    }

    function fullscreenOn(screen: string): bool {
        return !!root.fullscreenByMonitor[screen];
    }

    function fullscreenWindowOn(screen: string): var {
        return root.fullscreenByMonitor[screen] ?? null;
    }

    function switchTo(id: int): void {
        root.send(`hl.dsp.focus({ workspace = ${id} })`, `workspace ${id}`);
    }

    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? ""

    Binding {
        target: Focus
        property: "focusedScreen"
        value: root.focusedScreen
    }

    readonly property string requestSocket: Hyprland.requestSocketPath

    signal windowOpened(addr: string, title: string, cls: string)

    signal windowClosed(addr: string)

    signal configReloaded

    readonly property var refreshes: ({
            openwindow: ["toplevels"],
            closewindow: ["toplevels"],
            movewindow: ["toplevels"],
            changefloatingmode: ["toplevels"],
            fullscreen: ["toplevels"],
            pin: ["toplevels"],
            minimized: ["toplevels"],
            togglegroup: ["toplevels"],
            moveintogroup: ["toplevels"],
            moveoutofgroup: ["toplevels"],
            workspace: ["workspaces", "monitors", "toplevels"],
            focusedmon: ["monitors"],
            createworkspace: ["workspaces", "monitors"],
            destroyworkspace: ["workspaces", "monitors"],
            renameworkspace: ["workspaces"],
            activespecial: ["workspaces", "monitors", "toplevels"],
            moveworkspace: ["workspaces", "monitors", "toplevels"],
            monitoradded: ["workspaces", "monitors", "toplevels"],
            monitorremoved: ["workspaces", "monitors", "toplevels"]
        })

    property var owed: ({})

    property string lastActive: ""

    function owe(event: string): void {
        root.oweKinds(root.refreshes[event.replace(/v2$/, "")]);
    }

    function oweKinds(wanted: var): void {
        if (!wanted)
            return;
        const next = Object.assign({}, root.owed);
        for (const kind of wanted)
            next[kind] = true;
        root.owed = next;
        if (!coalesce.running)
            coalesce.start();
    }

    Timer {
        id: coalesce

        interval: 30
        onTriggered: {
            const due = root.owed;
            root.owed = {};
            if (due.workspaces)
                Hyprland.refreshWorkspaces();
            if (due.monitors)
                Hyprland.refreshMonitors();
            if (due.toplevels)
                Hyprland.refreshToplevels();
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            const n = event.name;

            if (n === "openwindow") {
                const parts = (event.data ?? "").split(",");
                const addr = root.windowAddress(parts[0]);

                if (addr)
                    root.windowOpened(addr, parts.slice(3).join(","), parts[2] ?? "");

                if (addr && root.takeClaim())
                    root.focusAddress(addr);
            }

            if (n === "closewindow") {
                const gone = root.windowAddress(event.data);
                if (gone) {
                    delete root.remembered[gone];
                    if (root.focusedAddress === gone)
                        root.focusedAddress = "";
                    root.forgetFocus(gone);

                    root.windowClosed(gone);
                }
            }

            if (n === "configreloaded")
                root.configReloaded();

            if (n === "activewindowv2") {
                const now = root.windowAddress(event.data);
                if (now !== root.lastActive) {
                    root.lastActive = now;
                    root.oweKinds(["toplevels"]);
                }
                if (now) {
                    root.focusedAddress = now;
                    root.noteFocus(root.monitorOf(now) || root.focusedScreen, now);
                }
            }

            if (n === "activespecial") {
                const data = event.data ?? "";
                const cut = data.lastIndexOf(",");
                const monitor = cut >= 0 ? data.slice(cut + 1) : root.focusedScreen;
                const name = cut >= 0 ? data.slice(0, cut) : data;
                root.noteSpecial(monitor, name);
            }

            root.owe(n);
        }
    }
}
