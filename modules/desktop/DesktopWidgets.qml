pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.modules.panel
import qs.modules.wallpaper
import qs.services
import "placement.js" as Placement

PanelWindow {
    id: win

    readonly property string output: win.screen?.name ?? ""
    readonly property var cfg: Config.values.widgets
    readonly property bool bare: Hypr.windowsOn(win.output) === 0
    readonly property var windowRects: Hypr.shownClientsOn(win.screen).map(c => c.lastIpcObject).filter(o => o?.at && o?.size && o.mapped !== false && !o.hidden).map(o => Qt.rect(o.at[0] - (win.screen?.x ?? 0), o.at[1] - (win.screen?.y ?? 0), o.size[0], o.size[1]))
    readonly property bool wanted: Config.loaded && DesktopLayout.loaded && win.cfg.enabled && !Hypr.fullscreenOn(win.output)
    readonly property bool held: LivePreview.holds("widgets", win.output)
    readonly property bool lifted: win.held && backing.settled
    readonly property var settingsRects: win.lifted ? LivePreview.windowsOn(win.screen) : []
    readonly property bool showing: win.wanted && (win.held || win.cfg.shown !== "empty" || win.bare)
    readonly property bool live: win.showing || shown.value > 0.002

    readonly property real margin: Math.max(Compositor.gapsOut, Appearance.padding.large)
    property var reserve: ({
            top: 0,
            right: 0,
            bottom: 0,
            left: 0
        })
    readonly property rect area: Qt.rect(win.reserve.left + win.margin, win.reserve.top + win.margin, Math.max(0, win.width - win.reserve.left - win.reserve.right - win.margin * 2), Math.max(0, win.height - win.reserve.top - win.reserve.bottom - win.margin * 2))

    property var blankItems: []
    readonly property var widgets: [clock, weather, media, system, limits, builds, actions, reminders].concat(win.blankItems)
    readonly property var grid: Placement.grid(win.area, Appearance.padding.huge, Appearance.padding.large)
    readonly property Item carried: win.widgets.find(w => w.visible && (w.dragging || w.pull)) ?? null
    readonly property bool raising: win.widgets.some(w => w.visible && w.overlaid)
    readonly property var restRects: win.widgets.map(w => w.visible ? w.restRect : null)
    readonly property var asides: Placement.aside(win.restRects, win.settingsRects[0] ?? null, win.area, win.grid.gap)
    readonly property var homeRects: win.widgets.map(w => w.visible ? w.homeRect : null)
    property var claims: []
    property var cells: ({})
    readonly property bool opened: sheet.open || win.editing || win.answering || win.widgets.some(w => w.visible && (w.expanded || w.resizing))
    readonly property bool grabbing: win.widgets.some(w => w.held)
    readonly property var heights: ({
            clock: clock.visible ? clock.restBox.height : 0,
            weather: weather.visible ? weather.restBox.height : 0,
            media: media.visible ? media.restBox.height : 0,
            system: system.visible ? system.restBox.height : 0,
            limits: limits.visible ? limits.restBox.height : 0,
            builds: builds.visible ? builds.restBox.height : 0,
            actions: actions.visible ? actions.restBox.height : 0,
            reminders: reminders.visible ? reminders.restBox.height : 0
        })

    function othersOf(w: Item): var {
        return win.widgets.filter(o => o !== w && o.visible && o.restHeight > 0).map(o => o.restRect);
    }

    function touch(key: string): void {
        win.claims = [key, ...win.claims.filter(k => k !== key)];
    }

    function resolve(): void {
        if (win.carried)
            return;
        const shown = win.widgets.filter(w => w.visible && w.restHeight > 0);
        const homes = {};
        const cells = {};
        for (const w of shown) {
            homes[w.key] = w.homeRect;
            cells[w.key] = Placement.cellsOf(w.restBox, win.grid);
        }
        win.claims = Placement.reclaim(win.claims, win.cells, cells, Object.keys(DesktopLayout.shifts[win.output] ?? {}));
        win.cells = cells;
        const away = Placement.pushed(Placement.ranked(shown.map(w => w.key), win.claims), homes, win.grid);
        const moved = {};
        for (const w of shown)
            if (away[w.key])
                moved[w.key] = w.placeFor(away[w.key].x, away[w.key].y);
        DesktopLayout.displace(win.output, moved);
    }

    function report(): void {
        const items = {};
        for (const w of win.widgets)
            if (w.visible && w.restHeight > 0)
                items[w.key] = {
                    x: Math.round(w.restRect.x),
                    y: Math.round(w.restRect.y),
                    width: Math.round(w.restRect.width),
                    height: Math.round(w.restRect.height)
                };
        if (win.output && win.width > 0)
            Desk.tell(win.output, {
                width: Math.round(win.width),
                height: Math.round(win.height),
                gap: win.grid.gap,
                items
            });
    }

    function arrange(spots: var): void {
        if (win.carried || !DesktopLayout.loaded)
            return;
        const moving = win.widgets.filter(w => w.visible && w.restHeight > 0 && spots?.[w.key]);
        if (!moving.length)
            return;
        win.settle();
        const taken = win.widgets.filter(w => w.visible && w.restHeight > 0 && !moving.includes(w)).map(w => w.restRect);
        for (const w of moving) {
            const at = spots[w.key];
            const free = Placement.freeSpot(Number(at.x) || 0, Number(at.y) || 0, w.restBox.width, w.restBox.height, taken, win.grid);
            DesktopLayout.place(win.output, w.key, Placement.placeAt(free.x, free.y, w.restBox.width, w.restBox.height, win.area));
            taken.push(Qt.rect(free.x, free.y, w.restBox.width, w.restBox.height));
            win.touch(w.key);
        }
    }

    Connections {
        target: Desk

        function onArranged(screen: string, spots: var): void {
            if (screen === win.output)
                win.arrange(spots);
        }
    }

    function closeAll(except: Item): void {
        if (!except) {
            win.editingWidget = null;
            win.creatingWidget = false;
            win.questionWidget = null;
        }
        for (const w of win.widgets)
            if (w !== except)
                w.close();
    }

    function syncBlanks(): void {
        const list = [];
        for (let i = 0; i < blankRepeater.count; i++) {
            const item = blankRepeater.itemAt(i);
            if (item)
                list.push(item);
        }
        win.blankItems = list;
    }

    function settle(): void {
        for (const w of win.widgets)
            if (w.visible && !DesktopLayout.homeOf(win.output, w.key))
                DesktopLayout.place(win.output, w.key, w.home);
    }

    property Item asked: null
    property Item editingWidget: null
    property bool creatingWidget: false
    property var createContext: null
    property string editMode: "widget"
    property var editPreGrab: null
    property point editAt: Qt.point(0, 0)
    property Item questionWidget: null
    property point questionAt: Qt.point(0, 0)
    readonly property bool editing: win.editingWidget !== null || win.creatingWidget
    readonly property bool answering: win.questionWidget !== null
    readonly property bool typing: win.editing || win.answering || win.widgets.some(w => w.visible && w.wantsKeys)
    property bool claiming: false

    onTypingChanged: {
        win.claiming = win.typing && !desk.Window.active;
        if (win.claiming)
            claim.restart();
    }

    function menu(w: Item, x: real, y: real): void {
        win.closeAll(w);
        win.editingWidget = null;
        win.creatingWidget = false;
        win.questionWidget = null;
        win.asked = w;
        const reshape = !w.resizable ? [] : [
            {
                icon: "open_in_full",
                label: "Resize",
                run: () => w.startResize()
            }
        ].concat(w.span ? [
            {
                icon: "fit_screen",
                label: "Reset size",
                run: () => w.fitSpace()
            }
        ] : []);
        const items = [
            {
                icon: "aspect_ratio",
                label: "Size",
                pane: w.isBlank ? blankSizePane : sizePane
            },
            ...reshape,
            {
                icon: "tune",
                label: "Widget options",
                pane: optionsPane
            },
            {
                icon: "restart_alt",
                label: "Reset position",
                apart: true,
                run: () => DesktopLayout.forget(win.output, w.key)
            }
        ];
        if (w.isBlank) {
            items.push({
                icon: "delete",
                label: "Remove widget",
                run: () => {
                    WidgetEditor.forgetWidget(w.key);
                    DesktopLayout.removeBlank(w.key);
                }
            });
        }
        sheet.popup(x, y, items, -1);
    }

    function desktopMenu(x: real, y: real): void {
        win.closeAll(null);
        win.asked = null;
        const addItems = [];
        if (WidgetEditor.available) {
            addItems.push({
                icon: "auto_awesome",
                label: "Create with AI",
                run: () => win.openCreate(x, y)
            });
        }
        addItems.push({
            icon: "crop_square",
            label: "Create blank",
            run: () => win.createBlankAt(x, y)
        });
        sheet.popup(x, y, [
            {
                icon: "add_box",
                label: "Add widget",
                children: addItems
            },
            {
                icon: "tune",
                label: "Widget settings",
                apart: true,
                run: () => Panels.open("settings", {
                    screen: win.output,
                    page: "widgets"
                })
            }
        ], -1);
    }

    function openCreate(x: real, y: real): void {
        sheet.close();
        win.editingWidget = null;
        win.editPreGrab = null;
        win.editMode = "create";
        win.editAt = Qt.point(x, y);
        win.createContext = {
            output: win.output,
            at: {
                x: Math.round(x),
                y: Math.round(y)
            },
            grid: {
                px: Math.round(win.grid.px * 100) / 100,
                py: Math.round(win.grid.py * 100) / 100,
                gap: Math.round(win.grid.gap * 100) / 100,
                areaWidth: Math.round(win.area.width),
                areaHeight: Math.round(win.area.height)
            }
        };
        win.creatingWidget = true;
    }

    function createBlankAt(x: real, y: real): void {
        const bw = Placement.cellSpan(16, win.grid.px, win.grid.gap);
        const bh = Placement.cellSpan(3, win.grid.py, win.grid.gap);
        const occupied = win.widgets.filter(w => w.visible && w.restHeight > 0).map(w => w.restRect);
        const spot = Placement.freeSpot(x - bw / 2, y - bh / 2, bw, bh, occupied, win.grid);
        const where = Placement.placeAt(spot.x, spot.y, bw, bh, win.area);
        const key = DesktopLayout.createBlank(win.output, where, 16, 3);
        win.touch(key);
        win.settle();
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: win.lifted ? "transparent" : "black"
    surfaceFormat.opaque: false
    exclusiveZone: 0
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: win.lifted ? WlrLayer.Top : win.held ? WlrLayer.Bottom : WlrLayer.Background
    WlrLayershell.namespace: "banditshell-desktop"
    WlrLayershell.keyboardFocus: !win.typing ? WlrKeyboardFocus.None : win.claiming ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    onShowingChanged: if (!win.showing) {
        win.closeAll(null);
        sheet.close();
    }
    onRestRectsChanged: {
        tidy.restart();
        Qt.callLater(win.report);
    }
    onHomeRectsChanged: tidy.restart()
    onCarriedChanged: if (win.carried)
        gridLines.card = win.carried

    mask: Region {
        item: win.live && !win.held ? catcher : null
    }

    Timer {
        id: claim

        interval: 400
        onTriggered: win.claiming = false
    }

    Timer {
        id: tidy

        interval: 250
        onTriggered: win.resolve()
    }

    Timer {
        interval: 60000
        repeat: true
        running: win.live && win.cfg.weather && Weather.wanted
        triggeredOnStart: true
        onTriggered: Weather.keepFresh()
    }

    Timer {
        interval: 400
        repeat: true
        running: win.lifted
        onTriggered: Hypr.resync()
    }

    Follow {
        id: shown

        target: win.showing ? 1 : 0
        speed: Appearance.animation.settleSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    WallpaperLayer {
        anchors.fill: parent
        visible: !win.lifted
        output: win.output
    }

    LazyLoader {
        id: backing

        property bool settled: false

        active: win.held
        onActiveChanged: if (!backing.active)
            backing.settled = false

        PanelWindow {
            screen: win.screen
            color: "black"
            exclusiveZone: 0
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "banditshell-desktop"
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WallpaperLayer {
                anchors.fill: parent
                output: win.output
            }

            Timer {
                interval: 300
                running: true
                onTriggered: backing.settled = true
            }
        }
    }

    Item {
        id: around

        anchors.fill: parent
        visible: false
        layer.enabled: win.settingsRects.length > 0

        Repeater {
            model: win.settingsRects

            delegate: SquircleRect {
                required property rect modelData

                x: modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height
                color: "white"
            }
        }
    }

    GlassSource {
        id: glass

        anchors.fill: parent
        source: Wallpaper.enabled && win.wanted ? Wallpaper.faceOf(Wallpaper.shownOn(win.output)) : ""
        focusPoint: Wallpaper.focusOn(win.output, Wallpaper.shownOn(win.output))
    }

    Backdrop {
        id: backdrop

        source: Wallpaper.enabled ? Wallpaper.faceOf(Wallpaper.shownOn(win.output)) : ""
        focusPoint: glass.focusPoint
        screen: Qt.size(win.width, win.height)
        region: clock.visible ? Qt.rect(clock.x, clock.y, clock.width, clock.height) : Qt.rect(0, 0, 0, 0)
    }

    readonly property GlassSource under: underLoader.item ?? glass

    Loader {
        id: underLoader

        anchors.fill: parent
        active: win.raising || sheet.open || win.editing || win.answering

        sourceComponent: GlassSource {
            source: glass.source
            focusPoint: glass.focusPoint

            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: desk
                live: true
            }
        }
    }

    MouseArea {
        id: catcher

        Accessible.ignored: true

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton)
                win.desktopMenu(m.x, m.y);
            else if (win.opened)
                win.closeAll(null);
        }
    }

    GridLines {
        id: gridLines

        property Item card: null

        x: win.area.x - win.grid.gap / 2
        y: win.area.y - win.grid.gap / 2
        width: win.area.width + win.grid.gap
        height: win.area.height + win.grid.gap
        pitch: Qt.vector2d(win.grid.px, win.grid.py)
        box: gridLines.card ? Qt.rect(gridLines.card.x - x, gridLines.card.y - y, gridLines.card.width, gridLines.card.height) : Qt.rect(0, 0, 0, 0)
        reach: gridLines.card ? Math.max(gridLines.card.width, gridLines.card.height) * 0.75 : 1
        colour: Appearance.withAlpha(Appearance.colour.text, 0.28)
        opacity: gridShown.value * shown.value
        visible: gridShown.value > 0.002

        Follow {
            id: gridShown

            target: win.carried ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }
    }

    Item {
        id: landingMark

        property rect at: Qt.rect(0, 0, 0, 0)
        readonly property rect wanted: win.carried ? win.carried.target : Qt.rect(0, 0, 0, 0)

        onWantedChanged: if (win.carried && landingMark.wanted.width > 0) {
            landingMark.at = landingMark.wanted;
            landingMark.held = win.carried.corner;
        }
        property real held: Appearance.rounding.large
        readonly property real corner: Math.min(landingMark.held, landingMark.width / 2, landingMark.height / 2)

        x: markX.value
        y: markY.value
        width: markW.value
        height: markH.value

        Follow {
            id: markX

            target: landingMark.at.x
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            onTargetChanged: if (gridShown.value < 0.01)
                markX.snap()
        }

        Follow {
            id: markY

            target: landingMark.at.y
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            onTargetChanged: if (gridShown.value < 0.01)
                markY.snap()
        }

        Follow {
            id: markW

            target: landingMark.at.width
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            onTargetChanged: if (gridShown.value < 0.01)
                markW.snap()
        }

        Follow {
            id: markH

            target: landingMark.at.height
            speed: Appearance.animation.revealSpeed
            epsilon: 0.5
            onTargetChanged: if (gridShown.value < 0.01)
                markH.snap()
        }
        opacity: gridShown.value * shown.value
        visible: gridShown.value > 0.002 && landingMark.width > 0

        SquircleRect {
            anchors.fill: parent
            anchors.margins: -1
            radius: landingMark.corner + 1
            strokeWidth: 3
            stroke: Appearance.withAlpha(Appearance.colour.ink, 0.35)
        }

        SquircleRect {
            anchors.fill: parent
            radius: landingMark.corner
            color: Appearance.withAlpha(Appearance.colour.paper, 0.07)
            strokeWidth: 1.5
            stroke: Appearance.withAlpha(Appearance.colour.paper, 0.6)
        }
    }

    Item {
        id: desk

        Accessible.role: Accessible.Pane
        Accessible.name: "Desktop widgets"

        anchors.fill: parent
        enabled: win.live
        Window.onActiveChanged: if (desk.Window.active)
            win.claiming = false
        opacity: shown.value
        layer.enabled: win.settingsRects.length > 0
        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            maskSource: around
        }

        ClockWidget {
            id: clock

            asked: win.asked === clock || win.editingWidget === clock || win.questionWidget === clock
            parent: clock.overlaid ? above : desk
            output: win.output
            backdrop: clock.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(clock)] ?? 0
            neighbours: win.othersOf(clock)
            heights: win.heights
            visible: win.cfg.clock
            running: win.live
            ink: backdrop.lightInk ? Appearance.colour.paper : Appearance.colour.ink
            backed: backdrop.busy
            onOpened: win.closeAll(clock)
            onMoved: {
                win.touch(clock.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(clock, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(clock, x, y)
        }

        WeatherWidget {
            id: weather

            asked: win.asked === weather || win.editingWidget === weather || win.questionWidget === weather
            parent: weather.overlaid ? above : desk
            output: win.output
            backdrop: weather.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(weather)] ?? 0
            neighbours: win.othersOf(weather)
            heights: win.heights
            visible: win.cfg.weather && Weather.ready
            onOpened: win.closeAll(weather)
            onMoved: {
                win.touch(weather.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(weather, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(weather, x, y)
        }

        MediaWidget {
            id: media

            asked: win.asked === media || win.editingWidget === media || win.questionWidget === media
            parent: media.overlaid ? above : desk
            output: win.output
            backdrop: media.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(media)] ?? 0
            neighbours: win.othersOf(media)
            heights: win.heights
            visible: win.cfg.media && !media.hiddenNow
            running: win.live
            onOpened: win.closeAll(media)
            onMoved: {
                win.touch(media.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(media, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(media, x, y)
        }

        SystemWidget {
            id: system

            asked: win.asked === system || win.editingWidget === system || win.questionWidget === system
            parent: system.overlaid ? above : desk
            output: win.output
            backdrop: system.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(system)] ?? 0
            neighbours: win.othersOf(system)
            heights: win.heights
            visible: win.cfg.system
            running: win.live && win.cfg.system
            covered: !win.lifted && Placement.hiddenBy(Qt.rect(system.x, system.y, system.width, system.height), win.windowRects)
            onOpened: win.closeAll(system)
            onMoved: {
                win.touch(system.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(system, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(system, x, y)
        }

        AgentLimitsWidget {
            id: limits

            asked: win.asked === limits || win.editingWidget === limits || win.questionWidget === limits
            parent: limits.overlaid ? above : desk
            output: win.output
            backdrop: limits.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(limits)] ?? 0
            neighbours: win.othersOf(limits)
            heights: win.heights
            visible: win.cfg.limits && limits.providerIds.length > 0
            running: win.live && win.cfg.limits
            onOpened: win.closeAll(limits)
            onMoved: {
                win.touch(limits.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(limits, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(limits, x, y)
        }

        BuildQueueWidget {
            id: builds

            asked: win.asked === builds || win.editingWidget === builds || win.questionWidget === builds
            parent: builds.overlaid ? above : desk
            output: win.output
            backdrop: builds.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(builds)] ?? 0
            neighbours: win.othersOf(builds)
            heights: win.heights
            visible: win.cfg.buildQueue && BuildQueue.ready
            onOpened: win.closeAll(builds)
            onMoved: {
                win.touch(builds.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(builds, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(builds, x, y)
        }

        ActionRunsWidget {
            id: actions

            asked: win.asked === actions || win.editingWidget === actions || win.questionWidget === actions
            parent: actions.overlaid ? above : desk
            output: win.output
            backdrop: actions.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(actions)] ?? 0
            neighbours: win.othersOf(actions)
            heights: win.heights
            visible: win.cfg.actionRuns && ActionRuns.ready
            running: win.live && win.cfg.actionRuns
            onOpened: win.closeAll(actions)
            onMoved: {
                win.touch(actions.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(actions, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(actions, x, y)
        }

        RemindersWidget {
            id: reminders

            asked: win.asked === reminders || win.editingWidget === reminders || win.questionWidget === reminders
            parent: reminders.overlaid ? above : desk
            output: win.output
            backdrop: reminders.overlaid ? win.under : glass
            area: win.area
            grid: win.grid
            aside: win.asides[win.widgets.indexOf(reminders)] ?? 0
            neighbours: win.othersOf(reminders)
            heights: win.heights
            visible: win.cfg.reminders && Reminders.ready && Reminders.rows.count > 0
            running: win.live && win.cfg.reminders
            onOpened: win.closeAll(reminders)
            onMoved: {
                win.touch(reminders.key);
                win.settle();
            }
            onMenuAsked: (x, y) => win.menu(reminders, x, y)
            onEditBadgeAsked: (x, y) => win.openQuestions(reminders, x, y)
        }

        Repeater {
            id: blankRepeater

            model: DesktopLayout.blanks

            onItemAdded: win.syncBlanks()
            onItemRemoved: (index, item) => {
                win.blankItems = win.blankItems.filter(w => w !== item);
                Qt.callLater(win.syncBlanks);
            }

            delegate: BlankWidget {
                id: blankCard

                required property string modelData

                key: blankCard.modelData
                asked: win.asked === blankCard || win.editingWidget === blankCard || win.questionWidget === blankCard
                parent: blankCard.overlaid ? above : desk
                output: win.output
                backdrop: blankCard.overlaid ? win.under : glass
                area: win.area
                grid: win.grid
                aside: win.asides[win.widgets.indexOf(blankCard)] ?? 0
                neighbours: win.othersOf(blankCard)
                heights: win.heights
                visible: true
                onOpened: win.closeAll(blankCard)
                onMoved: {
                    win.touch(blankCard.key);
                    win.settle();
                }
                onMenuAsked: (x, y) => win.menu(blankCard, x, y)
                onEditBadgeAsked: (x, y) => win.openQuestions(blankCard, x, y)
            }
        }
    }

    Item {
        id: above

        anchors.fill: parent
        enabled: win.live
        opacity: shown.value
    }

    function openQuestions(w: Item, x: real, y: real): void {
        sheet.close();
        win.editingWidget = null;
        const job = WidgetEditor.jobFor(w.key);
        if (job?.status === "failed") {
            WidgetEditor.dismissJob(w.key);
            win.questionWidget = null;
            win.editMode = job.mode || "widget";
            win.editPreGrab = null;
            win.editAt = Qt.point(x, y);
            win.editingWidget = w;
            return;
        }
        win.questionAt = Qt.point(x, y);
        win.questionWidget = w;
    }

    Connections {
        target: win.asked

        function onVisibleChanged(): void {
            if (win.asked && !win.asked.visible)
                sheet.close();
        }
    }

    Connections {
        target: win.editingWidget

        function onVisibleChanged(): void {
            if (win.editingWidget && !win.editingWidget.visible)
                win.editingWidget = null;
        }
    }

    ActionSheet {
        id: sheet

        anchors.fill: parent
        z: 100
        backdrop: win.under
        margins: ({
                top: win.area.y - sheet.edge,
                right: win.width - win.area.x - win.area.width - sheet.edge,
                bottom: win.height - win.area.y - win.area.height - sheet.edge,
                left: win.area.x - sheet.edge
            })
        onClosed: win.asked = null
    }

    Loader {
        id: editor

        readonly property bool wanted: win.editingWidget !== null || win.creatingWidget

        anchors.fill: parent
        z: 110
        active: false
        onWantedChanged: if (editor.wanted)
            editor.active = true

        sourceComponent: WidgetEditPrompt {
            id: editPrompt

            property bool built: false

            Component.onCompleted: editPrompt.built = true
            widget: editPrompt.built ? win.editingWidget : null
            mode: win.editMode
            createOpen: editPrompt.built && win.creatingWidget
            createContext: win.createContext
            preGrab: win.editPreGrab
            backdrop: win.under
            area: win.area
            anchor: win.editAt
            onClosed: {
                win.editingWidget = null;
                win.creatingWidget = false;
                win.createContext = null;
                win.editPreGrab = null;
            }
        }
    }

    Loader {
        id: questionPrompt

        readonly property bool wanted: win.questionWidget !== null

        anchors.fill: parent
        z: 115
        active: false
        onWantedChanged: if (questionPrompt.wanted)
            questionPrompt.active = true

        sourceComponent: WidgetQuestionPrompt {
            id: askPrompt

            property bool built: false

            Component.onCompleted: askPrompt.built = true
            widget: askPrompt.built ? win.questionWidget : null
            backdrop: win.under
            area: win.area
            anchor: win.questionAt
            onClosed: win.questionWidget = null
        }
    }

    Component {
        id: sizePane

        SizePicker {
            widget: win.asked
            grid: win.grid
            backdrop: win.under
            onRestPicked: (situation, size) => {
                win.touch(win.asked.key);
                win.asked.setRestIn(situation, size);
            }
            onOpensPicked: size => DesktopLayout.setOpens(win.asked.key, size)
        }
    }

    Component {
        id: blankSizePane

        BlankSizePicker {
            widget: win.asked
        }
    }

    Component {
        id: optionsPane

        WidgetOptions {
            widget: win.asked
            grid: win.grid
            onRestPicked: (situation, size) => {
                win.touch(win.asked.key);
                win.asked.setRestIn(situation, size);
            }
            onEditAsked: (mode, grab) => {
                const target = win.asked;
                const at = Qt.point(sheet.atX, sheet.atY);
                sheet.close();
                win.editMode = mode || "widget";
                win.editPreGrab = grab ?? null;
                win.editAt = at;
                win.editingWidget = target;
            }
        }
    }

    DebugOverlay {
        name: "desktop"
    }
}
