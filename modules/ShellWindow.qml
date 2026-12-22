pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.arc
import qs.modules.calculator
import qs.modules.cheatsheet
import qs.modules.clipboard
import qs.modules.island
import qs.modules.keyboard
import qs.modules.media
import qs.modules.password
import qs.modules.menu
import qs.modules.quickcontrols
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.panel
import qs.modules.session
import qs.modules.settings
import qs.modules.sidebar
import qs.modules.stream
import qs.modules.wallpaper
import qs.modules.windows
import qs.services

PanelWindow {
    id: win

    readonly property Menus menus: menuLayer
    readonly property Launcher launcher: launcherLayer

    readonly property LazyPanel wallpapers: wallpaperLayer
    readonly property LazyPanel session: sessionLayer

    readonly property LazyPanel calculator: calcLayer

    readonly property LazyPanel keyboard: keyboardLayer

    readonly property LazyPanel keyring: keyringLayer

    readonly property LazyPanel hotkeys: cheatLayer

    readonly property LazyPanel media: mediaLayer

    readonly property LazyPanel settings: settingsLayer

    readonly property LazyPanel whatsNew: whatsNewLayer

    readonly property Island island: islandLayer
    readonly property Chassis frame: chassis
    readonly property QuickControls quickControls: quickLayer
    readonly property bool arcEngaged: Config.values.arc.enabled
    property string modeIcon: ""
    property string modeName: ""

    readonly property var statusItems: sidebar.menuItems
    readonly property var statusKeys: sidebar.menuKeys
    readonly property bool cursorOnShell: onShell.hovered

    readonly property var usage: Usage
    readonly property var clipboardHistory: Clipboard

    readonly property var panels: [launcherLayer, wallpaperLayer, sessionLayer, cheatLayer, calcLayer, mediaLayer, whatsNewLayer]

    readonly property bool panelOpen: win.panels.some(panel => panel.open)
    readonly property bool covering: win.panels.some(panel => panel.open && panel !== mediaLayer && !(panel === launcherLayer && launcherLayer.aside))

    property bool claiming: false

    readonly property bool underFullscreen: Hypr.fullscreenOn(win.screen?.name ?? "")

    readonly property bool launcherAbove: win.underFullscreen && (launcherLayer.open || launcherLayer.drawnHeight > 0)

    onLauncherAboveChanged: if (!win.launcherAbove)
        Qt.callLater(() => {
            launcherLayer.stackBefore(wallpaperLayer);
            if (launcherLayer.open)
                launcherLayer.concept?.input?.forceActiveFocus();
        })

    readonly property bool passwordAbove: win.underFullscreen && (keyringLayer.open || (keyringLayer.item?.shown ?? false))

    onPasswordAboveChanged: Qt.callLater(() => {
        if (!win.passwordAbove)
            keyringLayer.stackBefore(tip);
        if (keyringLayer.open)
            keyringLayer.item.takeKeys();
    })

    onUnderFullscreenChanged: if (win.underFullscreen) {
        win.closePanels(null, false);
        menuLayer.hide();
        sidebarSheet.close();
    }

    Component.onCompleted: {
        Trace.mark(`window ${win.screen?.name ?? ""}`);
        Shell.register(win);
        resumer.start();
    }
    Component.onDestruction: Shell.unregister(win)

    readonly property var named: ({
            launcher: launcherLayer,
            wallpapers: wallpaperLayer,
            session: sessionLayer,
            calculator: calcLayer,
            hotkeys: cheatLayer,
            media: mediaLayer
        })

    readonly property string memoryKey: `screen ${win.screen?.name ?? ""}`

    readonly property var remembered: ({
            panel: Object.keys(win.named).find(name => win.named[name].open) ?? "",
            menu: menuLayer.pinned ? menuLayer.currentKey : "",
            keyboard: keyboardLayer.open,
            quickControls: quickLayer.pinned,
            island: islandLayer.pinned
        })

    property bool resumed: false

    onRememberedChanged: if (win.resumed)
        Relaunch.keep(win.memoryKey, win.remembered)

    Timer {
        id: resumer

        property var was: null
        property int tries: 0

        interval: 200
        repeat: true

        onTriggered: {
            if (!win.resumed) {
                resumer.was = Relaunch.recall(win.memoryKey);
                win.named[resumer.was?.panel ?? ""]?.show();
                if (resumer.was?.keyboard)
                    keyboardLayer.show();
                quickLayer.pinned = !!resumer.was?.quickControls;
                islandLayer.pinned = !!resumer.was?.island;
                win.resumed = true;
            }
            const menu = resumer.was?.menu ?? "";
            if (!menu || menuLayer.open || win.openMenu(menu, true) || ++resumer.tries >= 25)
                resumer.stop();
        }
    }

    function closeOthers(opening: Item): void {
        Keyring.refuse();
        for (const window of Shell.windows)
            window.closePanels(opening, window === win);
        if (win.underFullscreen)
            win.closePanels(launcherLayer, true);
    }

    function closePanels(opening: Item, here: bool): void {
        sidebarSheet.close();
        for (const panel of win.panels)
            if (panel !== opening)
                panel.hide();
        if (quickLayer !== opening)
            quickLayer.pinned = false;
        if (arcLoader.item && arcLoader.item !== opening)
            arcLoader.item.hide();
        if (menuLayer.needsKeyboard)
            menuLayer.hide();
        if (here)
            return;
        islandLayer.pinned = false;
        islandLayer.task = "";
    }

    function takeKeyboard(): void {
        if (body.Window.active)
            return;
        win.claiming = true;
        claim.restart();
    }

    function openMenu(key: string, pin = true): bool {
        if (win.underFullscreen)
            return false;
        const entry = sidebar.entryFor(key);
        const beside = streamPanel.item?.anchorFor(key) ?? null;
        const source = beside ?? sidebar.iconFor(key);
        if (!entry || !source)
            return false;

        const centre = source.mapToItem(menuLayer, source.width / 2, source.height / 2);
        menuLayer.show(key, entry.heading ?? entry.title, entry.body, beside ? centre.x : centre.y, pin, !!beside);
        return true;
    }

    function pressMark(opens: var): void {
        if (opens?.menu)
            win.openMenu(opens.menu, true);
        else if (opens?.settings)
            Settings.openAt(win.screen?.name ?? "", opens.settings, opens.row ?? "");
        else if (opens?.stops === "awake")
            Idle.awake = false;
        else if (opens?.stops === "recording")
            ScreenRecorder.stop();
        else if (opens?.cycles === "layout")
            Keymap.next();
    }

    function act(notice: var): void {
        if (notice.mock && notice.kind !== "music")
            return;
        switch (notice.kind) {
        case "launch":
            islandLayer.close();
            Hypr.focusClient([].concat(...Object.values(Hypr.clients)).find(c => Launching.fits(notice.rec, Hypr.classOf(c))) ?? null);
            return;
        case "dictation":
            islandLayer.close();
            win.launcher.showPage("clip ", "speech");
            return;
        case "recording":
            ScreenRecorder.stop();
            return;
        case "external":
        case "timer":
        case "alarm":
            Activities.activate(notice);
            return;
        case "privacy":
            if (notice.data?.menu)
                win.openMenu(notice.data.menu, true);
            return;
        case "music":
            if (notice.origin && !mediaLayer.open) {
                islandLayer.handOff();
                mediaLayer.build().showFrom(notice.origin);
            } else {
                islandLayer.close();
                mediaLayer.show();
            }
            break;
        case "held":
            islandLayer.close();
            launcherLayer.show(notice.why === "fullscreen" ? "notifications unread " : "notifications held ");
            break;
        case "kernel":
            if (!SystemUpgrade.start())
                Pacman.upgrade();
            break;
        case "restart":
            sessionLayer.show();
            break;
        case "download":
            System.reveal(notice.path);
            break;
        case "settings":
            islandLayer.close();
            Settings.openAt(win.screen?.name ?? "", "", notice.row);
            return;
        }
        if (notice.key)
            Notices.settle(notice.key);
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    WlrLayershell.keyboardFocus: win.underFullscreen ? WlrKeyboardFocus.None : (keyringLayer.item?.needsKeyboard ?? false) || (settingsLayer.item?.holdsKeys ?? false) || win.covering || win.claiming || quickLayer.pinned || menuLayer.needsKeyboard || sidebarSheet.open ? WlrKeyboardFocus.Exclusive : mediaLayer.open || menuLayer.wantsEscape || islandLayer.wantsEscape || settingsLayer.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    WlrLayershell.namespace: "banditshell"

    readonly property int border: Appearance.sizes.border

    mask: Region {
        width: win.width
        height: win.height

        Region {
            intersection: Intersection.Subtract
            x: chassis.holeX
            y: chassis.holeY
            width: chassis.holeWidth
            height: chassis.holeHeight
        }

        Region {
            intersection: Intersection.Combine
            item: menuLayer.open ? menuLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: launcherLayer.open && !launcherLayer.aside ? launcherLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: wallpaperLayer.open ? wallpaperLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: sessionLayer.open ? sessionLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: calcLayer.open ? calcLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: keyboardLayer.open ? keyboardLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: cheatLayer.open ? cheatLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: mediaLayer.open ? mediaLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Subtract
            item: mediaLayer.open ? islandLayer.passItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: settingsLayer.open ? settingsLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: whatsNewLayer.open ? whatsNewLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: settingsLayer.open ? (settingsLayer.item?.toastMask ?? null) : null
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare ? null : launchEdge.maskItem
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare ? null : windowEdge.maskItem
        }

        Region {
            intersection: Intersection.Combine
            item: windowEdge.lifted ? windowEdge.grabItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare ? null : islandLayer.grabItem
        }

        Region {
            intersection: Intersection.Combine
            item: corner.any ? corner.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: keyringLayer.open ? keyringLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: sidebarSheet.open ? sidebarSheet : null
        }

        Region {
            intersection: Intersection.Combine
            item: pressAway.watching ? pressAway : null
        }

        Region {
            intersection: Intersection.Combine
            item: glance.timeItem
        }

        Region {
            intersection: Intersection.Combine
            item: quickLayer.active ? quickLayer.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare || win.arcEngaged ? null : quickLayer.grabItem
        }

        Region {
            intersection: Intersection.Combine
            item: arcLoader.item?.active ? arcLoader.item.maskItem : null
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare || !win.arcEngaged ? null : (arcLoader.item?.grabItem ?? null)
        }

        Region {
            intersection: Intersection.Combine
            item: Appearance.bare ? null : settingsCorner.maskItem
        }

        Region {
            intersection: Intersection.Intersect
            width: win.underFullscreen ? 0 : win.width
            height: win.underFullscreen ? 0 : win.height
        }
    }

    FullscreenBorder {
        id: fullscreenBorder

        screen: win.screen
        chassis: chassis
        covering: win.underFullscreen && Appearance.sizes.fullscreenEdge
        hosting: win.launcherAbove || win.passwordAbove
        taking: win.launcherAbove && launcherLayer.open || win.passwordAbove && keyringLayer.open
        hostedBlobs: body.lowered([...launcherLayer.blobs, ...keyringLayer.blobs])
        backdrop: fullscreenBehind

        ScreenBackdrop {
            id: fullscreenBehind

            anchors.fill: parent
            z: -1
            output: win.screen?.name ?? ""
            screenOrigin: Qt.point(win.screen?.x ?? 0, win.screen?.y ?? 0)
            live: fullscreenBorder.yielded && fullscreenBorder.progress < 0.999
            active: fullscreenBorder.visible && !chassis.bare
        }
    }

    IdleInhibitor {
        window: win
        enabled: Idle.awake
    }

    FocusScope {
        id: body

        anchors.fill: parent
        focus: true
        visible: !fullscreenBorder.yielded

        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Escape)
                return;

            Appearance.instantly();
            const open = win.panels.find(panel => panel.open);
            if (open)
                open.hide();
            else if (quickLayer.pinned)
                quickLayer.pinned = false;
            else if (menuLayer.wantsEscape)
                menuLayer.hide();
            else if (islandLayer.wantsEscape)
                islandLayer.back();
            else
                return;

            event.accepted = true;
        }

        HoverHandler {
            id: onShell
        }

        Window.onActiveChanged: if (body.Window.active)
            win.claiming = false

        Timer {
            id: claim

            interval: 400
            onTriggered: win.claiming = false
        }

        function lowered(blobs: var): var {
            return chassis.streamReach ? blobs.map(b => Object.assign({}, b, {
                        y: b.y + chassis.streamReach
                    })) : blobs;
        }

        readonly property var barBlobs: chassis.sidebar ? sidebar.blobs.map(b => ({
                    x: b.x + sidebar.x,
                    y: b.y + sidebar.y,
                    w: b.w,
                    h: b.h,
                    radius: b.radius,
                    smooth: b.smooth
                })) : []

        WallpaperCover {
            anchors.fill: parent

            output: win.screen?.name ?? ""
            wanted: wallpaperLayer.open
        }

        ScreenBackdrop {
            id: behind

            anchors.fill: parent
            output: win.screen?.name ?? ""
            screenOrigin: Qt.point(win.screen?.x ?? 0, win.screen?.y ?? 0)
            live: chassis.reachesIn && !chassis.bare
            active: !chassis.bare
            clear: {
                const top = Math.max(chassis.band, chassis.streamed ? Appearance.sizes.streamHeight : 0);
                return Qt.rect(chassis.holeX, top, chassis.holeWidth, chassis.height - top - chassis.band);
            }
        }

        Chassis {
            id: chassis

            anchors.fill: parent
            backdrop: behind

            readable: settingsLayer.open || launcherLayer.reading

            panels: [...body.barBlobs, ...body.lowered([...menuLayer.blobs, ...launcherLayer.blobs, ...wallpaperLayer.blobs, ...launchEdge.blobs, ...quickLayer.blobs, ...sessionLayer.blobs, ...calcLayer.blobs, ...settingsLayer.blobs, ...keyringLayer.blobs]), ...keyboardLayer.blobs, ...tip.blobs, ...body.lowered(settingsCorner.blobs), ...body.lowered(glance.blobs)]
        }

        BandProgress {
            y: chassis.streamReach
            width: parent.width
            height: islandLayer.edge

            span: Math.round(islandLayer.largeWidth / 2)
            progress: islandLayer.lifted
        }

        Sidebar {
            id: sidebar

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: win.border
            anchors.bottomMargin: win.border
            width: chassis.barWidth
            visible: chassis.sidebar

            fullWidth: chassis.fullBarWidth
            expansion: chassis.railOpen

            menusShown: menuLayer.open
            openKey: menuLayer.currentKey

            pullSpan: Math.hypot(win.width, win.height)

            modeIcon: win.modeIcon
            modeName: win.modeName
            awake: Idle.awake

            glanceReach: Math.max(0, glance.footReach - win.border)
            glanceTime: glance.timeItem

            onMarkPressed: opens => win.pressMark(opens)
            onMenuAsked: (x, y, actions) => {
                const at = sidebar.mapToItem(sidebarSheet, x, y);
                if (!sidebarSheet.open)
                    sidebarSheet.giveBack = body.Window.activeFocusItem;
                sidebarSheet.popup(at.x, at.y, actions, -1);
            }
        }

        RestingGlance {
            id: glance

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            band: Math.max(0, chassis.topBand - chassis.streamReach)
            frame: chassis.band
            railRight: chassis.barWidth
            railOpen: chassis.railOpen
            sidebarShown: chassis.sidebar
            rail: chassis.rail
            bare: chassis.bare
            islandOut: islandLayer.out
            yielded: win.underFullscreen || fullscreenBorder.yielded

            onClockRequested: deliberate => sidebar.clockRequested(deliberate)
        }

        Loader {
            id: streamPanel

            anchors.fill: parent
            active: chassis.streamed || chassis.streamReach > 0 || streamPanel.status === Loader.Ready

            sourceComponent: StreamPanel {
                reach: chassis.streamReach

                openKey: menuLayer.fromTop ? menuLayer.currentKey : ""

                onMenuRequested: key => {
                    if (menuLayer.pinned && menuLayer.currentKey === key)
                        menuLayer.hide();
                    else
                        win.openMenu(key, true);
                }
            }
        }

        Connections {
            target: Settings

            function onSummoned(screen: string): void {
                if (screen !== "" && screen === (win.screen?.name ?? ""))
                    menuLayer.hide();
            }
        }

        Connections {
            target: sidebar.status

            function onRequested(key: string, deliberate: bool): void {
                if (deliberate && menuLayer.pinned && menuLayer.currentKey === key) {
                    menuLayer.hide();
                    return;
                }
                win.openMenu(key, deliberate);
            }

            function onReleased(): void {
                menuLayer.release();
            }
        }

        Connections {
            target: sidebar.tray

            function onRequested(key: string, deliberate: bool): void {
                if (deliberate && menuLayer.pinned && menuLayer.currentKey === key) {
                    menuLayer.hide();
                    return;
                }
                win.openMenu(key, deliberate);
            }
        }

        Connections {
            target: sidebar

            function onCalendarRequested(deliberate: bool): void {
                if (deliberate && menuLayer.pinned && menuLayer.currentKey === "calendar") {
                    menuLayer.hide();
                    return;
                }
                win.openMenu("calendar", deliberate);
            }

            function onCalendarPulled(): void {
                win.openMenu("calendar", true);
            }

            function onCalendarPullEnded(open: bool): void {
                if (!open)
                    menuLayer.hide();
            }

            function onClockRequested(deliberate: bool): void {
                if (deliberate && menuLayer.pinned && menuLayer.currentKey === "clock") {
                    menuLayer.hide();
                    return;
                }
                win.openMenu("clock", deliberate);
            }

            function onClockPulled(): void {
                win.openMenu("clock", true);
            }

            function onClockPullEnded(open: bool): void {
                if (!open)
                    menuLayer.hide();
            }

            function onUpdateRequested(deliberate: bool): void {
                if (deliberate && menuLayer.pinned && menuLayer.currentKey === "update") {
                    menuLayer.hide();
                    return;
                }
                win.openMenu("update", deliberate);
            }
        }

        NotificationCorner {
            id: corner

            backdrop: behind

            onStage: !win.screen?.name || !Focus.offStageScreen || win.screen.name === Focus.offStageScreen

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            inset: win.border + Appearance.sizes.gap
        }

        Menus {
            id: menuLayer

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            originX: chassis.barWidth
            inset: win.border

            shellHovered: onShell.hovered

            keyboardHeld: win.panelOpen
        }

        Item {
            id: pressAway

            readonly property bool watching: Shell.windows.some(w => w.menus.closesOnPressAway)

            anchors.fill: parent
            z: 300

            function inside(item: Item, at: point): bool {
                return item.visible && item.contains(item.mapFromItem(pressAway, at));
            }

            PointHandler {
                enabled: pressAway.watching
                acceptedButtons: Qt.AllButtons

                onActiveChanged: {
                    if (!active)
                        return;
                    const kept = pressAway.inside(menuLayer.maskItem, point.pressPosition) || pressAway.inside(sidebar.tray, point.pressPosition);
                    for (const other of Shell.windows)
                        if (other.menus.closesOnPressAway && !(kept && other === win))
                            other.menus.hide();
                }
            }
        }

        ActionSheet {
            id: sidebarSheet

            anchors.fill: parent
            z: 200
            backdrop: behind

            Keys.onPressed: event => event.accepted = sidebarSheet.key(event)

            property Item giveBack: null

            onClosed: {
                const back = sidebarSheet.giveBack;
                sidebarSheet.giveBack = null;
                if (sidebarSheet.activeFocus)
                    (back?.visible ? back : body).forceActiveFocus();
            }
        }

        Launcher {
            id: launcherLayer

            parent: win.launcherAbove ? fullscreenBorder.stage : body
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            originX: chassis.barWidth
            inset: win.launcherAbove ? fullscreenBorder.ring : win.border

            onOpenChanged: if (open)
                win.closeOthers(launcherLayer)
        }

        LazyPanel {
            id: wallpaperLayer

            name: "wallpapers"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            onOpenChanged: if (open)
                win.closeOthers(wallpaperLayer)

            panel: WallpaperPicker {
                screen: win.screen?.name ?? ""
            }
        }

        LazyPanel {
            id: sessionLayer

            name: "session"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            onOpenChanged: if (open)
                win.closeOthers(sessionLayer)

            panel: SessionMenu {}
        }

        LazyPanel {
            id: calcLayer

            name: "calculator"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            onOpenChanged: if (open)
                win.closeOthers(calcLayer)

            panel: CalculatorPanel {
                originX: chassis.barWidth
            }
        }

        LazyPanel {
            id: keyboardLayer

            name: "keyboard"
            anchors.fill: parent

            needed: Tablet.folded && Config.values.tablet.autoKeyboard

            panel: OnScreenKeyboard {
                originX: chassis.barWidth
                inset: win.border

                onDismissed: {
                    for (const window of Shell.windows)
                        window.keyboard.hide();
                }
            }
        }

        LazyPanel {
            id: cheatLayer

            name: "hotkeys"
            anchors.fill: parent

            onOpenChanged: if (open)
                win.closeOthers(cheatLayer)

            panel: CheatSheet {
                id: cheatSheet

                holeX: chassis.holeX
                holeY: chassis.holeY
                holeWidth: chassis.holeWidth
                holeHeight: chassis.holeHeight

                board: Config.get("cheatsheet.board")

                onBoardChanged: {
                    if (cheatSheet.board !== Config.get("cheatsheet.board"))
                        Config.set("cheatsheet.board", cheatSheet.board);
                }

                Connections {
                    target: Config.values

                    function onCheatsheetChanged(): void {
                        cheatSheet.board = Config.get("cheatsheet.board");
                    }
                }
            }
        }

        LazyPanel {
            id: mediaLayer

            name: "media"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            onOpenChanged: {
                if (mediaLayer.open)
                    win.closeOthers(mediaLayer);
                win.claiming = mediaLayer.open && !body.Window.active;
                if (win.claiming)
                    claim.restart();
            }

            onBuiltChanged: if (mediaLayer.built && islandLayer.eyeingMusic)
                mediaLayer.item.warm()

            panel: MediaController {
                border: win.border
            }
        }

        LazyPanel {
            id: settingsLayer

            name: "settings"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            needed: Settings.open && Settings.screenName === (win.screen?.name ?? "")

            onOpenChanged: if (open)
                win.closeOthers(settingsLayer)

            panel: SettingsPanel {
                originX: chassis.barWidth
                band: win.border
                backdrop: behind
                glassAt: Qt.point(0, chassis.streamReach)
                menuOpen: menuLayer.open
                yielded: win.panelOpen || menuLayer.open || Prompts.awayIn(settingsLayer.QsWindow.window) || (quickLayer.active && farEdge > win.width - quickLayer.panelWidth)
            }
        }

        LazyPanel {
            id: whatsNewLayer

            name: "whatsnew"
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            onOpenChanged: if (open)
                win.closeOthers(whatsNewLayer)

            panel: WhatsNewLog {
                entries: WhatsNew.log(WhatsNew.entries, WhatsNew.pending)
                unread: WhatsNew.pending.reduce((n, e) => n + e.changes.length, 0)
                holeX: chassis.holeX
                holeY: chassis.holeY
                holeWidth: chassis.holeWidth
                holeHeight: chassis.holeHeight
            }
        }

        LaunchEdge {
            id: launchEdge

            property var target: null

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            border: win.border
            span: launcherLayer.open ? wallpaperLayer.item?.panelWidth ?? wallpaperLayer.width : launcherLayer.panelWidth
            reach: launchEdge.target?.reach ?? 0
            bulge: launcherLayer.open ? launchEdge.span : launcherLayer.tabWidth || launchEdge.span

            armed: true

            property bool aimed: false

            property var leaving: null

            function aim(): void {
                if (launchEdge.aimed)
                    return;
                launchEdge.aimed = true;
                launchEdge.target = wallpaperLayer.open ? null : launcherLayer.open ? wallpaperLayer : launcherLayer;
                launchEdge.leaving = launchEdge.target === wallpaperLayer ? launcherLayer : null;
            }

            onPressed: {
                launchEdge.aimed = false;
                launchEdge.aim();
            }

            onDragged: (fraction, aside) => {
                launchEdge.aim();
                launchEdge.target?.dragTo(fraction, aside, launchEdge.grabOffset);

                launchEdge.leaving?.dragTo(1 - fraction, 0);
            }

            onFinished: open => {
                launchEdge.aim();
                launchEdge.target?.dragEnd(open);

                launchEdge.leaving?.dragEnd(!open);
                launchEdge.aimed = false;
                launchEdge.target = null;
                launchEdge.leaving = null;
            }
        }

        WindowEdge {
            id: windowEdge

            anchors.fill: parent
            screen: win.screen
            border: win.border

            fallback: launchEdge

            holeX: chassis.holeX
            holeY: chassis.holeY
            holeWidth: chassis.holeWidth
            holeHeight: chassis.holeHeight

            blocked: keyboardLayer.open || launcherLayer.open || wallpaperLayer.open || sessionLayer.open || cheatLayer.open || calcLayer.open || menuLayer.open
        }

        Island {
            id: islandLayer

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            z: mediaLayer.open ? 1 : 0
            border: win.border
            edge: Math.max(0, chassis.topBand - chassis.streamReach)

            keyboardHeld: win.panelOpen || menuLayer.needsKeyboard
            yielded: win.underFullscreen || fullscreenBorder.yielded

            onChosen: notice => win.act(notice)
            onEyeingMusicChanged: if (islandLayer.eyeingMusic) {
                if (mediaLayer.built)
                    mediaLayer.item.warm();
                else
                    mediaLayer.warm();
            }
        }

        QuickControls {
            id: quickLayer

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            border: win.border
            edgeless: win.arcEngaged
            hushed: win.arcEngaged

            onPinnedChanged: if (pinned)
                win.closeOthers(quickLayer)
        }

        Loader {
            id: arcLoader

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            active: win.arcEngaged

            sourceComponent: Arc {
                border: win.border
                engaged: win.arcEngaged

                onCommitted: win.closeOthers(arcLoader.item)
                onPageWanted: key => quickLayer.openPage(key, false)
            }
        }

        SettingsCorner {
            id: settingsCorner

            anchors.fill: parent
            anchors.topMargin: chassis.streamReach
            border: win.border

            onActivated: Settings.toggle(win.screen.name)
        }

        LazyPanel {
            id: keyringLayer

            name: "keyring"
            parent: win.passwordAbove ? fullscreenBorder.stage : body
            anchors.fill: parent
            anchors.topMargin: chassis.streamReach

            needed: Keyring.asked + Polkit.asked + PasswordRequest.asked > 0

            panel: PasswordPrompt {
                inset: win.passwordAbove ? fullscreenBorder.ring : win.border
            }
        }

        Tooltip {
            id: tip

            anchors.fill: parent
        }
    }

    TraceFrames {
        label: win.screen?.name ?? ""
    }

    DebugOverlay {
        name: "shell"
        table: true
    }
}
