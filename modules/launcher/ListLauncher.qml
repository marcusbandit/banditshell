pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import "search.js" as Search
import "../../services/launcher-aliases.js" as Aliases
import "placement.js" as Placement
import "../../services/chords.js" as Chords
import "../../services/colours.js" as Colours
import "../../services/plugin-protocol.js" as Protocol

LauncherConcept {
    id: root

    surface: panel
    input: query
    view: list
    rowPitch: Math.max(Appearance.sizes.rowHeight, Appearance.sizes.launcherIcon + Appearance.padding.small * 2)
    travel: panel.restLift
    tabWidth: panel.barHeight * 2

    readonly property real placedAt: (panel.restY + panel.barOffset) / Math.max(1, root.height)

    readonly property int resultCount: results.length
    readonly property string scrollInfo: `row ${root.selected} of ${root.results.length}, at ${Math.round(list.contentY)}/${Math.round(list.maxScroll)}`

    readonly property real viewWiden: 0.25
    property bool viewWide: false
    readonly property real viewWidth: Placement.pageWidth(Appearance.sizes.launcherWidth * (1 + root.viewWiden), root.viewWide, QsWindow.window?.screen?.width ?? root.width, QsWindow.window?.screen?.height ?? root.height, root.width - (root.inset + Appearance.sizes.melt) * 2)
    readonly property real panelWidth: Math.round(Appearance.sizes.launcherWidth + (root.viewWidth - Appearance.sizes.launcherWidth) * widen.value)
    readonly property real switchWidth: Math.round(Appearance.font.size.normal * Appearance.sizes.toggleWidth / Appearance.sizes.toggleHeight)


    property var capture: null

    readonly property var maskSpan: !root.capture && !root.shownView && search.query === query.text ? search.secretSpan : null

    function mirrorMask(): void {
        if (!root.maskSpan)
            return;
        const anchor = query.cursorPosition === query.selectionStart ? query.selectionEnd : query.selectionStart;
        maskedQuery.cursorPosition = anchor;
        maskedQuery.moveCursorSelection(query.cursorPosition, TextInput.SelectCharacters);
    }

    readonly property var argCommand: !root.capture && !root.shownView ? search.commandFor(root.input?.text ?? "") : null
    readonly property var argList: root.argCommand?.command.arguments ?? []
    property string argWord: ""
    property var argTexts: []
    property int argAt: 0
    property var argMissing: []

    onOpenChanged: {
        root.argWord = "";
        if (root.open)
            root.syncArgs();
    }

    onArgCommandChanged: root.syncArgs()

    function syncArgs(): void {
        const word = root.argCommand?.command.word ?? "";
        if (word === root.argWord && !root.argCommand?.rest)
            return;
        root.argWord = word;
        root.argMissing = [];
        if (!word)
            return;
        const rest = root.argCommand.rest;
        root.argTexts = Protocol.argumentsFrom(root.argCommand.command, rest);
        const empty = root.argTexts.findIndex(t => !t);
        root.argAt = empty < 0 ? root.argTexts.length - 1 : empty;
        Qt.callLater(root.enterArgs, rest ? `${word} ` : "");
    }

    function enterArgs(text: string): void {
        if (text)
            query.text = text;
        root.focusArg(root.argAt);
    }

    function argBox(index: int): var {
        return argRepeater.itemAt(index);
    }

    function focusArg(index: int): void {
        if (!root.argCommand || index < 0 || index >= root.argList.length)
            return;
        root.argAt = index;
        root.argBox(index)?.focusEnd();
    }

    function argCompletion(index: int): var {
        const arg = root.argList[index];
        return arg ? Protocol.completionOf(arg, root.argTexts[index] ?? "") : null;
    }

    function setArg(index: int, text: string): void {
        const next = root.argTexts.slice();
        next[index] = text;
        root.argTexts = next;
        root.argMissing = root.argMissing.filter(k => k !== root.argList[index]?.key);
    }

    function acceptArg(index: int): void {
        const hit = root.argCompletion(index);
        if (hit && hit.title.toLowerCase() !== (root.argTexts[index] ?? "").trim().toLowerCase())
            root.setArg(index, hit.title);
    }

    function leaveArgs(keepWord: bool): void {
        const word = root.argWord;
        query.text = keepWord ? word : "";
        query.cursorPosition = query.text.length;
        query.forceActiveFocus();
    }

    function runArgs(): void {
        const cmd = root.argCommand;
        if (!cmd)
            return;
        const read = Protocol.argumentValues(cmd.command, root.argTexts);
        root.argMissing = read.missing;
        if (read.missing.length) {
            root.focusArg(root.argList.findIndex(a => a.key === read.missing[0]));
            return;
        }
        cmd.source.runCommand(cmd.command.word, read.values);
    }

    function argKey(index: int, event: var): void {
        const box = root.argBox(index);
        const last = index === root.argList.length - 1;
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        switch (event.key) {
        case Qt.Key_Tab:
            root.acceptArg(index);
            root.focusArg(last ? index : index + 1);
            break;
        case Qt.Key_Backtab:
            root.focusArg(index - 1);
            break;
        case Qt.Key_Space:
            if (last || !plain)
                return;
            root.acceptArg(index);
            root.focusArg(index + 1);
            break;
        case Qt.Key_Right:
            if (box.input.cursorPosition < box.input.text.length || last)
                return;
            root.acceptArg(index);
            root.focusArg(index + 1);
            break;
        case Qt.Key_Left:
            if (box.input.cursorPosition > 0)
                return;
            if (index > 0)
                root.focusArg(index - 1);
            else if (root.argTexts.every(t => !t))
                root.leaveArgs(true);
            break;
        case Qt.Key_Backspace:
            if (box.input.text)
                return;
            if (index > 0)
                root.focusArg(index - 1);
            else
                root.leaveArgs(true);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.runArgs();
            break;
        case Qt.Key_Escape:
            root.leaveArgs(false);
            break;
        case Qt.Key_Up:
        case Qt.Key_Down:
        case Qt.Key_PageUp:
        case Qt.Key_PageDown:
            root.pressKey(event);
            return;
        default:
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier) && ![Qt.Key_A, Qt.Key_C, Qt.Key_V, Qt.Key_X, Qt.Key_Z, Qt.Key_Y, Qt.Key_Backspace, Qt.Key_Delete, Qt.Key_Home, Qt.Key_End].includes(event.key))
                root.pressKey(event);
            return;
        }
        event.accepted = true;
    }
    property string beforeCapture: ""

    property var shownView: null
    property Component viewComponent: null
    property string viewWord: ""

    readonly property var results: root.capture ? search.keyed([Object.assign({}, root.capture.row, {
                    detail: root.capture.said || root.capture.row.detail
                })]) : root.answer?.row ? Search.withoutRow(search.rows, root.answer.row.key) : search.rows
    readonly property var detailStarts: Search.sharedStarts(root.results.map(r => r.header ? "" : String(r.detail ?? "")))
    property int selected: 0
    property bool intoList: false

    readonly property real headerPitch: Appearance.font.line.small + Appearance.padding.normal + Appearance.padding.small

    readonly property var fits: ({})
    property int fitTick: 0

    function noteFit(key: string, height: real): void {
        if (!key || root.fits[key] === height)
            return;
        root.fits[key] = height;
        root.fitTick++;
    }

    function fitOf(key: string): real {
        return root.fitTick >= 0 ? root.fits[key] ?? root.rowPitch : root.rowPitch;
    }

    readonly property int buttonLimit: 3

    property bool symbolsOpen: false

    readonly property var symbolKeys: Search.SYMBOL_KEYS

    function insert(text: string): void {
        root.input.insert(root.input.cursorPosition, text);
        root.input.forceActiveFocus();
    }

    readonly property bool filtering: !!root.shownView?.filters
    readonly property var pageSecret: root.shownView ? viewLoader.item?.secretAsk ?? null : null

    function focusInput(): void {
        if (root.pageSecret)
            pageSecretField.land();
        else if (root.pageHolds)
            viewLoader.item.takeFocus();
        else
            query.forceActiveFocus();
    }

    readonly property bool pageHolds: !!root.shownView && !!viewLoader.item?.holdsFocus
    readonly property bool pageReads: !!root.shownView && !!viewLoader.item?.readsLong

    onPageSecretChanged: {
        pageSecretField.clear();
        Qt.callLater(root.focusInput);
    }
    onPageHoldsChanged: Qt.callLater(root.focusInput)

    function escapeView(): void {
        if (viewLoader.item?.claimEscape?.())
            return;
        if (Config.values.launcher.escape === "close")
            root.hide();
        else
            root.closeView();
    }
    property string queryBeforeView: ""
    property bool backCloses: false

    function present(view: var): void {
        if (view.filters)
            Appearance.instantly();
        else
            Appearance.instant = false;
        root.morph();
        if (view.filters)
            root.queryBeforeView = view.restore ?? query.text;
        root.viewWord = view.text ?? "";
        root.viewWide = !!view.wide;
        root.viewComponent = view.component;
        root.shownView = root.pageChoice ? Object.assign({}, view, {
            choice: root.pageChoice
        }) : view;
        root.pageChoice = "";
        if (view.filters) {
            query.text = view.filter ?? "";
            query.cursorPosition = query.text.length;
            viewIn.snap();
            widen.snap();
            reshape.snap();
        }
        Qt.callLater(root.focusInput);
    }

    function closeView(): void {
        if (root.backCloses) {
            root.hide();
            return;
        }
        if (root.filtering)
            Appearance.instantly();
        root.morph();
        if (root.filtering) {
            query.text = root.queryBeforeView;
            query.cursorPosition = query.text.length;
        }
        root.shownView = null;
        Qt.callLater(root.focusInput);
    }

    property string pageChoice: ""

    function showPage(text: string, choice: string): void {
        root.show(text);
        root.backCloses = true;
        root.pageChoice = choice ?? "";
        search.openPending();
    }

    function chooseFilter(): void {
        const page = viewLoader.item;
        if (!page?.choices?.length)
            return;
        const at = choicePill.mapToItem(sheet, choicePill.width / 2, choicePill.height);
        sheet.popup(at.x, at.y, page.choices.map((c, i) => ({
                    icon: c.icon,
                    label: c.label,
                    run: () => page.choose(i)
                })), page.choice);
    }

    function morph(): void {
        if (!root.morphing) {
            reshape.value = grow.value;
            reshape.velocity = 0;
        }
        root.morphing = true;
    }

    property bool morphing: false

    function back(): void {
        if (root.shownView)
            root.closeView();
        else if (root.symbolsOpen)
            root.symbolsOpen = false;
        else
            root.hide();
    }

    answerless: search.intent || !!root.capture || !!root.shownView || assistantCard.shown

    spokenAnswer: root.capture || root.shownView || assistantCard.shown ? null : search.timeAnswer

    LauncherSearch {
        id: search

        query: root.filtering ? root.queryBeforeView : root.input?.text ?? ""
        screenName: root.screenName
        quiet: !!root.capture || !!root.shownView
        active: root.open
        target: root.restoreTo
        presents: true
        presenting: !!root.shownView

        onLaunch: what => root.launch(what)
        onLeave: what => {
            root.hide();
            what();
        }
        onRetype: text => {
            root.input.text = text;
            root.input.cursorPosition = text.length;
        }
        onInquire: row => root.startCapture("ask", row)
        onPresent: view => root.present(view)
        onSteer: id => Qt.callLater(root.steerArmed, id)
    }

    readonly property int pinnedLimit: 12
    readonly property int tileColumns: Math.ceil(root.pinnedLimit / 2)

    readonly property var pinnedApps: Config.values.launcher.list.pinned ? Apps.starredApps.slice(0, root.pinnedLimit) : []
    readonly property var recentApps: Config.values.launcher.list.recents ? Apps.recent(root.tileColumns, root.pinnedApps) : []

    readonly property int pinnedRows: Math.ceil(root.pinnedApps.length / root.tileColumns)

    readonly property var tiles: {
        const out = [];
        const place = (apps, pinned, firstRow) => apps.forEach((entry, i) => {
                const row = Math.floor(i / root.tileColumns);
                const across = Math.min(root.tileColumns, apps.length - row * root.tileColumns);
                out.push({
                    entry: entry,
                    pinned: pinned,
                    row: firstRow + row,
                    slot: i % root.tileColumns - (across - 1) / 2
                });
            });
        place(root.pinnedApps, true, 0);
        place(root.recentApps, false, root.pinnedRows);
        return out;
    }

    readonly property bool quick: !root.capture && !root.shownView && !query.text && root.tiles.length > 0
    property int tile: 0
    property bool tileKeyed: false
    property var tileTrail: null

    property int lifted: -1
    property int liftedTo: -1
    property var landing: null

    readonly property bool asking: sheet.open

    property Item tipHost: null

    function tip(item: Item, text: string, drop: real, on: bool): void {
        if (!on) {
            if (root.tipHost === item)
                root.tipHost = null;
            return;
        }
        root.tipHost = item;
        hint.text = text;
        const at = item.mapToItem(panel, item.width / 2, drop);
        hint.x = Math.round(at.x - hint.width / 2);
        hint.y = Math.round(at.y + Appearance.padding.small);
    }

    readonly property real longestFrame: 1 / 60

    onQuickChanged: {
        root.tile = 0;
        root.tileTrail = null;
        root.tileKeyed = false;
    }
    onTilesChanged: root.tile = Math.min(root.tile, Math.max(0, root.tiles.length - 1))

    onShowing: {
        root.backCloses = false;
        root.pageChoice = "";
        root.intoList = false;
        root.tileKeyed = false;
        root.unsized = true;
        root.symbolsOpen = false;
        FileSearch.forget();
    }

    onCleared: {
        search.arrangeNow();
        root.selected = Math.max(0, Search.nextPickable(root.results, 0, 1));
        root.tile = 0;
        root.tileTrail = null;
        if (root.unsized) {
            root.unsized = false;
            grow.value = panel.implicitHeight;
            gridIn.snap();
        }
    }

    onHidden: {
        FileSearch.halt();
        sheet.close();
        root.lifted = -1;
        root.liftedTo = -1;
        root.landing = null;
        Assistant.following = false;
        if (!Assistant.inPlace)
            Assistant.launcherClosed();
        root.capture = null;
        if (root.filtering)
            root.input.text = "";
        root.shownView = null;
        root.morphing = false;
        viewIn.snap();
        widen.snap();
        search.armed = "";
        search.colourEdit = null;
    }

    function accept(): void {
        search.arrangeNow();
        if (root.capture || root.shownView)
            return;
        if (assistantCard.busy)
            return;
        if (assistantCard.holds) {
            assistantCard.primary();
            return;
        }
        if (root.copyAnswer())
            return;

        if (root.quick) {
            const entry = root.tiles[root.tile]?.entry;
            if (entry)
                root.launch(() => Apps.launch(entry));
            return;
        }

        const row = root.results[root.selected];
        if (row?.ask)
            root.startCapture("ask", row);
        else if (row && !row.header)
            search.activate(row);
        else
            root.hide();
    }

    function move(delta: int): void {
        if (root.quick) {
            root.answerHolds = false;
            assistantCard.released = true;
            root.tile = (root.tile + delta + root.tiles.length) % root.tiles.length;
            return;
        }
        const at = Search.stepTarget(root.results, root.selected, delta, root.answerHolds || assistantCard.holds);
        if (at < 0)
            return;
        root.intoList = true;
        root.moveTo(at);
    }

    function page(rows: int): void {
        if (root.quick)
            return;
        root.intoList = true;
        root.moveTo(root.selected + rows);
    }

    function stepRow(direction: int): void {
        const step = Search.trailStep(root.tiles, root.tile, direction, root.tileTrail);
        if (step.to < 0)
            return;
        root.tileTrail = step.trail;
        root.tile = step.to;
    }

    function shiftTile(step: int): void {
        const t = root.tiles[root.tile];
        if (t?.pinned && Search.shiftTarget(root.pinnedApps.indexOf(t.entry), step, root.pinnedApps.length) >= 0 && Apps.moveStarred(t.entry, step))
            root.tile += step;
    }

    function lift(index: int): void {
        root.lifted = index;
        root.liftedTo = index;
        root.tile = index;
    }

    function dragTile(x: real, y: real): void {
        root.liftedTo = Search.nearestTile(x, y, root.pinnedApps.length, root.tileColumns, quickLaunch.cell, quickLaunch.width / 2);
    }

    function dropTile(x: real, y: real): void {
        if (root.lifted < 0)
            return;
        root.landing = {
            id: root.pinnedApps[root.lifted]?.id ?? "",
            from: root.lifted,
            to: root.liftedTo,
            x: x,
            y: y
        };
        Qt.callLater(root.landTile);
    }

    function landTile(): void {
        const landing = root.landing;
        if (!landing)
            return;
        root.lifted = -1;
        root.liftedTo = -1;
        if (landing.to >= 0 && landing.from !== landing.to && Apps.moveStarred(root.pinnedApps[landing.from], landing.to - landing.from))
            root.tile = landing.to;
        root.landing = null;
    }

    function claimTileKey(event: var): bool {
        root.tileKeyed = root.tileKeyed || [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Home, Qt.Key_End].includes(event.key);
        const held = event.modifiers & Qt.ControlModifier;
        switch (event.key) {
        case Qt.Key_Left:
            if (held)
                root.shiftTile(-1);
            else
                root.move(-1);
            return true;
        case Qt.Key_Right:
            if (held)
                root.shiftTile(1);
            else
                root.move(1);
            return true;
        case Qt.Key_Up:
            root.stepRow(-1);
            return true;
        case Qt.Key_Down:
            root.stepRow(1);
            return true;
        case Qt.Key_Home:
            root.tile = 0;
            return true;
        case Qt.Key_End:
            root.tile = root.tiles.length - 1;
            return true;
        }
        return false;
    }

    function startCapture(kind: string, row: var): void {
        root.beforeCapture = root.capture ? root.beforeCapture : query.text;
        search.armed = "";
        root.capture = {
            kind: kind,
            row: Object.assign({}, row, {
                key: row.id ?? row.key,
                label: search.nameOf(row)
            }),
            said: ""
        };
        query.text = kind === "alias" ? search.aliasOf[row.id ?? row.key] ?? "" : kind === "ask" ? row.ask.suggestion ?? "" : "";
        query.selectAll();
        Qt.callLater(query.forceActiveFocus);
    }

    function endCapture(text: string): void {
        root.capture = null;
        query.text = text;
        query.cursorPosition = text.length;
    }

    function commitAlias(): void {
        const row = root.capture.row;
        const alias = Aliases.cleanAlias(query.text);
        const holder = Aliases.aliasHolder(Config.values.launcher.aliases, alias, row.key, held => !!search.rowById(held));
        if (holder) {
            root.capture = Object.assign({}, root.capture, {
                said: `taken by ${holder}`
            });
            return;
        }
        Config.set("launcher.aliases", Aliases.withAlias(Config.values.launcher.aliases, row.key, alias, row.label));
        root.endCapture(alias || root.beforeCapture);
    }

    function commitAsk(): void {
        const typed = query.text.trim();
        if (!typed)
            return;
        const after = root.capture.row.ask.take(typed);
        root.endCapture(typeof after === "string" ? after : root.beforeCapture);
    }

    function takeHotkey(event: var): bool {
        const got = LauncherHotkeys.chordFrom(event);
        if (got.waiting)
            return true;
        const row = root.capture.row;
        const holder = got.chord ? LauncherHotkeys.holderOf(got.chord, row.key) : "";
        const own = got.chord ? LauncherHotkeys.ownHolderOf(got.chord, row.key) : "";
        if (own && root.capture.overwrite === got.chord) {
            LauncherHotkeys.take(row.key, got.chord, row.label);
            root.endCapture(root.beforeCapture);
            return true;
        }
        if (got.said || holder) {
            root.capture = Object.assign({}, root.capture, {
                said: got.said || (own ? `taken by ${holder}, press it again to take it over` : `taken by ${holder}`),
                overwrite: own ? got.chord : ""
            });
            return true;
        }
        LauncherHotkeys.set(row.key, got.chord, row.label);
        root.endCapture(root.beforeCapture);
        return true;
    }

    function claimCaptureKey(event: var): bool {
        if (event.key === Qt.Key_Escape && !(event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier))) {
            root.endCapture(root.beforeCapture);
            return true;
        }
        if (root.capture.kind === "hotkey")
            return root.takeHotkey(event);
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.capture.kind === "ask")
                root.commitAsk();
            else
                root.commitAlias();
            return true;
        }
        return event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab;
    }

    function claimKey(event: var): bool {
        search.arrangeNow();
        if (root.capture)
            return root.claimCaptureKey(event);

        if (root.argCommand && [Qt.Key_Tab, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
            if (event.key === Qt.Key_Tab)
                root.focusArg(root.argAt);
            else
                root.runArgs();
            return true;
        }

        if (root.shownView && !sheet.open) {
            if (event.key === Qt.Key_Escape && !(event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier))) {
                root.escapeView();
                return true;
            }
            if (viewLoader.item?.claimKey(event))
                return true;
            if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier) && viewLoader.item?.choices?.length) {
                root.chooseFilter();
                return true;
            }
            return false;
        }

        if (sheet.open) {
            if (!sheet.key(event))
                sheet.close();
            return true;
        }

        if (event.key === Qt.Key_Escape && search.armed) {
            search.armed = "";
            return true;
        }

        if (event.key === Qt.Key_Escape && !(event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) && Config.values.launcher.escape === "close") {
            root.hide();
            return true;
        }

        if (Search.opensSheet(event.key, event.modifiers) && root.answerHolds && root.answer?.row) {
            root.ask(answerCard, root.answer.row, answerCard.width / 2, answerCard.height / 2);
            return true;
        }
        if (Search.opensSheet(event.key, event.modifiers, root.quick)) {
            const item = root.quick ? tileRepeater.itemAt(root.tile) : list.itemAtIndex(root.selected);
            if (item)
                root.ask(item, root.quick ? root.tiles[root.tile].entry : root.results[root.selected], item.width / 2, item.height / 2);
            return true;
        }

        if (root.quick)
            return root.claimTileKey(event);

        if (Search.caretKey(event.key, query.text !== "", root.intoList))
            return false;

        if (event.key === Qt.Key_Backtab && search.path) {
            search.retype(Search.parentQuery(query.text, System.home));
            return true;
        }

        const row = root.results[root.selected];
        if (event.key === Qt.Key_Tab && (search.complete(row) || search.complete(root.results.find(r => r.kind === "suggest")) || search.complete(root.results.find(r => r.tab))))
            return true;
        if (row?.card && !root.answerHolds && !assistantCard.holds && Search.rowMayClaim(event.key, event.modifiers) && list.itemAtIndex(root.selected)?.claimRowKey(event))
            return true;
        const chord = row && !row.header && !root.answerHolds && !assistantCard.holds ? LauncherHotkeys.pressedChord(event) : "";
        const bound = chord ? root.actionsFor(row).find(a => a.chord && Chords.sameChord(a.chord, chord)) : null;
        if (bound) {
            bound.run();
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier) && row && !row.header && !root.answerHolds) {
            if (!row.armed)
                Search.secondaryAction(root.actionsFor(row))?.run();
            return true;
        }

        if (row?.slider && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            const stride = row.slider.step ?? 0.05;
            const step = (event.modifiers & Qt.ShiftModifier ? stride / 5 : stride) * (event.key === Qt.Key_Left ? -1 : 1);
            if (row.slider.nudge)
                row.slider.nudge(step);
            else
                row.slider.set(Math.max(0, Math.min(row.slider.to, Math.round((row.slider.value() + step) * 100) / 100)));
            return true;
        }

        switch (event.key) {
        case Qt.Key_Home:
            root.moveTo(0);
            return true;
        case Qt.Key_End:
            root.moveTo(root.results.length - 1);
            return true;
        }
        return false;
    }

    function steer(id: string): void {
        const at = root.results.findIndex(r => r.id === id);
        if (at < 0)
            return;
        root.steered = true;
        root.selected = at;
    }

    function steerArmed(id: string): void {
        if (root.results.some(r => r.id === id))
            root.steer(id);
        else
            search.armed = "";
    }

    function shortcutActions(row: var): var {
        if (!search.runnable(row))
            return [];
        const id = row.id ?? row.key;
        const alias = search.aliasOf[id] ?? "";
        const hotkey = LauncherHotkeys.chordOf(id);
        const acts = [
            {
                icon: "label",
                label: alias ? `Change alias · ${alias}` : "Add alias",
                section: "Shortcuts",
                tucked: true,
                run: () => root.startCapture("alias", row)
            }
        ];
        if (LauncherHotkeys.possible && search.keyable(row))
            acts.push({
                icon: "keyboard",
                label: hotkey ? `Change hotkey · ${Chords.chordText(hotkey)}` : "Set hotkey",
                section: "Shortcuts",
                tucked: true,
                run: () => root.startCapture("hotkey", row)
            });
        if (hotkey && row.kind === "app")
            acts.push({
                icon: "visibility_off",
                label: LauncherHotkeys.toggles(id) ? "Hotkey only opens the app" : "Hotkey also hides the app",
                section: "Shortcuts",
                tucked: true,
                run: () => LauncherHotkeys.setToggle(id, !LauncherHotkeys.toggles(id))
            });
        if (alias)
            acts.push({
                icon: "label_off",
                label: "Remove alias",
                section: "Shortcuts",
                tucked: true,
                run: () => Config.set("launcher.aliases", Aliases.withAlias(Config.values.launcher.aliases, id, "", ""))
            });
        if (hotkey)
            acts.push({
                icon: "keyboard_hide",
                label: "Remove hotkey",
                section: "Shortcuts",
                tucked: true,
                run: () => LauncherHotkeys.clear(id)
            });
        return acts;
    }

    function actionsFor(what: var): var {
        if (what?.kind && what.kind !== "app")
            return search.actionsFor(what).concat(root.shortcutActions(what));
        const entry = what?.kind === "app" ? what.entry : what;
        const kept = Apps.isStarred(entry);
        const acts = [
            {
                icon: "rocket_launch",
                label: "Open",
                run: () => root.launch(() => Apps.launch(entry))
            }
        ];

        const full = !kept && Config.values.launcher.list.pinned && Apps.starredApps.length >= root.pinnedLimit;
        acts.push({
            icon: "push_pin",
            section: "Favorites",
            fill: kept,
            label: kept ? "Unpin" : full ? `Pinned grid is full (${root.pinnedLimit})` : "Pin",
            short: full ? "Grid full" : undefined,
            run: () => {
                if (!full)
                    Apps.setStarred(entry, !kept);
            }
        });

        acts.push(...search.appActions(entry).map(a => root.quick && a.arms === "forcequit" ? Object.assign({}, a, {
                run: () => {
                    search.retype(entry.name ?? "");
                    Qt.callLater(search.armForceQuit, entry);
                }
            }) : a));

        acts.push(...Search.foldedActions((entry.actions ?? []).map(action => ({
                        icon: "open_in_new",
                        label: action.name,
                        run: () => root.launch(() => Apps.launchAction(entry, action))
                    })), `${entry.name} actions`, 4));

        const at = root.quick ? root.pinnedApps.indexOf(entry) : -1;
        if (at > 0)
            acts.push({
                icon: "arrow_back",
                label: "Move left",
                section: "Manage",
                run: () => root.shiftTile(-1)
            });
        if (at >= 0 && at < root.pinnedApps.length - 1)
            acts.push({
                icon: "arrow_forward",
                label: "Move right",
                section: "Manage",
                run: () => root.shiftTile(1)
            });

        const row = what?.kind === "app" ? what : search.appRow(entry);
        acts.push(...root.shortcutActions(row));

        if (!root.quick)
            acts.push({
                icon: "delete",
                label: "Uninstall",
                alarm: true,
                tucked: true,
                run: () => {
                    search.armUninstall(entry);
                    root.steer(`app:${entry.id}`);
                }
            });

        return acts;
    }

    property point askedAt: Qt.point(0, 0)

    Connections {
        target: Files

        function onOpenersFound(path: string, kind: string, apps: var, who: string): void {
            if (who !== "launcher" || !root.open || path !== search.openersFor)
                return;
            search.openersFor = "";
            sheet.popup(root.askedAt.x, root.askedAt.y, Files.openerRows(path, kind, apps, what => root.launch(what)), 0);
        }
    }

    function ask(item: Item, entry: var, x: real, y: real): void {
        if (!entry || entry.header)
            return;
        const acts = root.actionsFor(entry);
        if (!acts.length)
            return;
        root.answerHolds = false;
        const at = item.mapToItem(sheet, x, y);
        root.askedAt = at;
        sheet.popup(at.x, at.y, Search.sectioned(acts));
    }

    function chooseRow(index: int): void {
        if (root.capture)
            return;
        root.answerHolds = false;
        assistantCard.released = true;
        root.selected = index;
        root.accept();
    }

    function moveTo(index: int): void {
        root.answerHolds = false;
        assistantCard.released = true;
        const n = root.results.length;
        if (n <= 0)
            return;
        const at = Math.max(0, Math.min(index, n - 1));
        root.steered = true;
        root.selected = root.results[at].header ? Math.max(0, Search.nextPickable(root.results, at, 1)) : at;
        list.reveal(root.selected);
    }

    property bool settled: true
    property bool retyping: false

    readonly property string answerColour: root.answerHolds && root.answer?.swatch ? root.answer.swatch : ""

    function takeColour(hex: string, done: bool): void {
        if (root.answerColour && peek.colour === root.answerColour) {
            const typed = done ? Colours.withColour(query.text, hex) : "";
            if (!typed || typed === query.text)
                return;
            root.retyping = true;
            query.text = typed;
            query.cursorPosition = typed.length;
            root.retyping = false;
            return;
        }
        const row = root.results[root.selected];
        if (row?.peekColour)
            search.colourEdit = {
                key: row.key,
                hex: hex
            };
    }

    Timer {
        id: settle

        interval: 160
        onTriggered: root.settled = true
    }

    Connections {
        target: root.input

        function onTextChanged(): void {
            if (root.retyping)
                return;
            root.intoList = false;
            if (root.capture?.said && root.capture.kind === "alias")
                root.capture = Object.assign({}, root.capture, {
                    said: ""
                });
            root.settled = false;
            settle.restart();
        }
    }

    property string listedQuery: ""
    property real listedAt: 0
    readonly property int seenAfter: 300
    property string selectedKey: ""
    property bool steered: false

    onSelectedChanged: root.selectedKey = root.results[root.selected]?.id ?? ""

    onResultsChanged: {
        Trace.note("results");
        if (search.query !== root.listedQuery) {
            root.listedQuery = search.query;
            root.listedAt = Date.now();
            root.steered = false;
        }
        const seen = !root.steered && Date.now() - root.listedAt >= root.seenAfter && !!root.selectedKey && root.selectedKey.indexOf("fallback:") !== 0;
        const kept = root.steered || seen ? root.results.findIndex(r => r.id === root.selectedKey) : -1;
        if (kept >= 0) {
            root.selected = kept;
            if (seen)
                list.reveal(kept);
            return;
        }
        root.steered = false;
        root.selected = Math.max(0, Search.nextPickable(root.results, 0, 1));
        root.selectedKey = root.results[root.selected]?.id ?? "";
        list.reset();
    }

    Follow {
        id: grow

        target: panel.implicitHeight
        speed: Appearance.animation.resizeSpeed
        epsilon: 0.5
        longestFrame: root.longestFrame
    }

    Follow {
        id: gridIn

        target: root.quick ? 1 : 0
        speed: Appearance.animation.resizeSpeed
        epsilon: 0.002
        longestFrame: root.longestFrame
    }

    property bool unsized: false

    onShownChanged: {
        panel.unjudge();
        Assistant.watching = root.shown;
    }
    onDraggingChanged: {
        panel.unjudge();
        panel.follow();
    }
    onDragAsideChanged: panel.follow()
    onDragFromChanged: panel.follow()

    Spring {
        id: stretch

        stiffness: Appearance.spring.stiffness * 1.9
        damping: 2 * Math.sqrt(stretch.stiffness * stretch.mass)
        epsilon: 0.002
    }

    Spring {
        id: wide

        target: panel.arrived ? 1 : 0
        stiffness: Appearance.spring.stiffness * 1.9
        damping: (root.dragging ? 1.6 : 2) * Math.sqrt(wide.stiffness * wide.mass)
        epsilon: 0.002
    }

    Spring {
        id: drift

        damping: 2 * Math.sqrt(drift.stiffness * drift.mass)
    }

    FrameAnimation {
        id: motion

        running: panel.unjudged || panel.visible && Math.abs(panel.speed) > 1

        onTriggered: panel.track(motion.frameTime)
    }

    Travel {
        id: reshape

        target: root.morphing ? panel.implicitHeight : reshape.value
        longestFrame: root.longestFrame

        onSettledChanged: if (reshape.settled && root.morphing) {
            grow.value = reshape.value;
            root.morphing = false;
        }
    }

    Travel {
        id: widen

        target: root.shownView ? 1 : 0
        epsilon: 0.002
        longestFrame: root.longestFrame
    }

    Travel {
        id: viewIn

        readonly property real listShown: Math.max(0, 1 - viewIn.value * 2)
        readonly property real viewShown: Math.max(0, viewIn.value * 2 - 1)

        target: root.shownView ? 1 : 0
        epsilon: 0.002
        longestFrame: root.longestFrame
    }

    Item {
        id: panel

        readonly property real barOffset: Appearance.padding.large + field.height / 2
        readonly property real barHeight: barOffset * 2

        readonly property real margin: root.inset + Appearance.sizes.melt
        readonly property real tallest: Math.min(root.height - margin * 2, barHeight + Appearance.padding.normal * 2 + separator.height + root.rowPitch * 10 + root.headerPitch * 2)

        readonly property real restY: Placement.restTop(root.height, Config.values.launcher.list.searchAt, barOffset, margin, tallest)

        readonly property real bandY: root.height - root.inset

        readonly property real restLift: bandY - liftedY
        readonly property real lift: restLift * root.revealed
        property real lastLift: 0
        property real speed: 0

        readonly property real stretchRoom: Appearance.sizes.melt
        readonly property real eagerness: barHeight * 0.5
        readonly property real letGo: barHeight * 1.5
        readonly property real reluctance: Math.max(0, Math.min(1, (restLift - lift) / letGo))

        readonly property real centredY: Math.max(root.inset, (root.height - fullHeight) / 2)

        readonly property real liftedY: restY + (centredY - restY) * widen.value

        readonly property real fullHeight: root.morphing ? reshape.value : grow.value

        property bool stuck: true
        property bool arrived: false
        property bool unjudged: false
        property real judgedLift: 0

        function follow(): void {
            if (root.dragging)
                drift.hold(root.dragFrom + root.dragAside);
            else
                drift.release();
        }

        readonly property real tabStretch: Math.max(-0.25, Math.min(0.6, stretch.value))
        readonly property real bodyStretch: Math.max(-0.06, Math.min(0.15, stretch.value))

        readonly property real tabShapeHeight: stuck ? lift : barHeight * (1 + tabStretch)
        readonly property real tabShapeWidth: stuck ? root.tabWidth * barHeight / Math.max(barHeight, lift) : root.tabWidth / (1 + tabStretch)

        function judgeArrival(): void {
            if (root.shown && root.dragging) {
                if (arrived && restLift - lift >= letGo)
                    arrived = false;
                else if (!arrived && restLift - lift < letGo * 0.5)
                    arrived = true;
                return;
            }
            if (root.dragging)
                arrived = lift >= restLift - eagerness || (arrived && lift >= restLift - eagerness - stretchRoom);
            else
                arrived = root.shown;
            if (Appearance.still)
                wide.snap();
        }

        function unjudge(): void {
            unjudged = true;
            if (Appearance.still)
                track(0);
        }

        function judge(): void {
            unjudged = false;
            const wasStuck = stuck;
            if (stuck && lift > barHeight + stretchRoom) {
                stuck = false;
                stretch.release();
                stretch.velocity *= 0.3;
                if (Appearance.still) {
                    stretch.target = 0;
                    stretch.snap();
                }
            } else if (!stuck && lift <= tabShapeHeight) {
                stuck = true;
            }
            if (stuck && (lift !== judgedLift || !wasStuck))
                stretch.hold(Math.max(0, lift / barHeight - 1));
            judgedLift = lift;
            judgeArrival();
        }

        function track(dt: real): void {
            if (unjudged)
                judge();
            if (Appearance.still) {
                speed = 0;
                lastLift = lift;
                stretch.target = 0;
                if (!stretch.held)
                    stretch.snap();
                return;
            }
            const t = Math.max(0.001, Math.min(dt, 0.1));
            speed += ((lift - lastLift) / t - speed) * (1 - Math.exp(-t / 0.05));
            lastLift = lift;
            stretch.target = !root.dragging ? 0 : Math.min(0.5, Math.abs(speed) / 6000) + (arrived && root.shown ? 0.12 * reluctance : 0);
        }

        onLiftChanged: unjudge()

        onVisibleChanged: if (!visible) {
            speed = 0;
            lastLift = lift;
        }

        x: Math.max(0, Math.min(root.width - width, (root.width - width) / 2 + drift.value))

        y: bandY - lift

        width: tabShapeWidth + (root.panelWidth / (1 + bodyStretch) - tabShapeWidth) * wide.value

        implicitHeight: Math.min(root.shownView ? Math.round(root.height * 0.75) : tallest, Appearance.padding.large * 2 + field.height + Appearance.padding.normal * 2 + separator.height + answerRow.height + (answerRow.visible ? Appearance.padding.normal : 0) + answerCard.height + (answerCard.visible ? Appearance.padding.normal : 0) + assistantCard.height + (assistantCard.visible ? Appearance.padding.normal : 0) + (symbols.visible ? symbols.height + Appearance.padding.normal : 0) + (root.shownView ? viewLoader.implicitHeight : root.quick ? quickLaunch.full : list.needed))

        height: Math.min(lift, tabShapeHeight + (fullHeight * (1 + bodyStretch) - tabShapeHeight) * wide.value)

        visible: height > 0

        Item {
            anchors.fill: parent
            clip: true
            opacity: Math.max(0, Math.min(1, wide.value))

            Column {
                id: layout

                x: Appearance.padding.large + (panel.width - root.panelWidth) / 2
                y: Appearance.padding.large
                width: root.panelWidth - Appearance.padding.large * 2
                spacing: Appearance.padding.normal

                transform: Scale {
                    origin.x: layout.width / 2
                    xScale: 1 / (1 + panel.bodyStretch)
                }

                Item {
                    id: field

                    width: parent.width
                    implicitHeight: Math.max(searchGlyph.implicitHeight, query.implicitHeight)
                    height: implicitHeight

                    Icon {
                        id: searchGlyph

                        Accessible.ignored: !root.shownView
                        Accessible.role: Accessible.Button
                        Accessible.name: "Back"
                        Accessible.onPressAction: if (root.shownView)
                            root.closeView()

                        anchors.left: parent.left
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter
                        width: Appearance.sizes.launcherIcon
                        size: Appearance.font.size.normal
                        name: root.shownView ? "arrow_back" : !root.capture ? "search" : root.capture.kind === "ask" ? root.capture.row.ask.icon : root.capture.kind === "alias" ? "label" : "keyboard"
                        color: root.shownView && backHover.hovered ? Appearance.colour.text : Appearance.colour.textFaint

                        HoverHandler {
                            id: backHover

                            enabled: !!root.shownView
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            enabled: !!root.shownView
                            onTapped: root.closeView()
                        }
                    }

                    TextInput {
                        id: query

                        Accessible.role: Accessible.Client
                        Accessible.ignored: true

                        anchors.left: searchGlyph.right
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.right: choicePill.visible ? choicePill.left : parent.right
                        anchors.rightMargin: choicePill.visible ? Appearance.padding.normal : 0
                        anchors.verticalCenter: parent.verticalCenter

                        font.family: Appearance.font.family
                        font.pixelSize: Appearance.font.size.normal
                        renderType: Text.NativeRendering
                        color: root.maskSpan ? "transparent" : Appearance.colour.text
                        selectionColor: root.maskSpan ? "transparent" : Qt.alpha(Appearance.colour.chosen, 0.3)
                        selectedTextColor: root.maskSpan ? "transparent" : Appearance.colour.text
                        clip: true

                        onCursorPositionChanged: root.mirrorMask()
                        onSelectionStartChanged: root.mirrorMask()
                        onSelectionEndChanged: root.mirrorMask()

                        readOnly: !!root.shownView && !root.filtering || !!root.argCommand
                        opacity: root.filtering ? 1 : viewIn.listShown
                        cursorVisible: (!root.shownView || root.filtering) && activeFocus

                        Keys.onPressed: event => root.pressKey(event)
                        onTextChanged: if (!root.shownView && !root.capture)
                            search.openPending()

                        StyledText {
                            id: queryHint

                            Accessible.ignored: true

                            anchors.verticalCenter: parent.verticalCenter
                            visible: !query.text

                            text: root.filtering ? root.shownView.placeholder ?? "" : !root.capture ? "Search, or ? for help" : root.capture.kind === "ask" ? root.capture.row.ask.prompt : root.capture.kind === "alias" ? `Alias for ${root.capture.row.label}` : `Press the keys for ${root.capture.row.label}`
                            font.pixelSize: Appearance.font.size.normal
                            color: Appearance.colour.textFaint
                        }
                    }

                    TextInput {
                        id: maskedQuery

                        Accessible.role: Accessible.Client
                        Accessible.ignored: true

                        anchors.fill: query
                        visible: !!root.maskSpan
                        enabled: false
                        readOnly: true
                        activeFocusOnPress: false
                        text: Search.masked(query.text, root.maskSpan)
                        font: query.font
                        renderType: Text.NativeRendering
                        color: Appearance.colour.text
                        selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
                        selectedTextColor: Appearance.colour.text
                        clip: true
                        opacity: query.opacity
                        cursorVisible: query.cursorVisible

                        onTextChanged: root.mirrorMask()
                    }

                    Item {
                        id: treeQuery

                        readonly property bool hidden: !!root.maskSpan || search.secretTyped
                        readonly property string shown: root.maskSpan ? maskedQuery.text : treeQuery.hidden ? "" : query.text
                        property string text: ""

                        Accessible.ignored: !!root.pageSecret
                        Accessible.role: Accessible.EditableText
                        Accessible.name: queryHint.text || root.viewWord
                        Accessible.description: treeQuery.hidden ? "Secret, text stays hidden" : ""
                        Accessible.editable: !query.readOnly
                        Accessible.searchEdit: true
                        Accessible.focusable: true
                        Accessible.focused: query.activeFocus

                        anchors.fill: query

                        onTextChanged: if (treeQuery.text !== treeQuery.shown && !treeQuery.hidden && !query.readOnly)
                            query.text = treeQuery.text

                        Binding on text {
                            value: treeQuery.shown
                        }
                    }

                    SecretField {
                        id: pageSecretField

                        anchors.left: searchGlyph.right
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                        visible: !!root.pageSecret
                        framed: false
                        capsLock: Keymap.capsLock
                        textSize: Appearance.font.size.normal
                        markSize: Appearance.font.size.normal
                        placeholder: root.pageSecret?.placeholder ?? ""
                        alarm: !!root.pageSecret?.alarm
                        busy: !!root.pageSecret?.busy

                        onCapsAsked: Keymap.refresh()
                        onAccepted: secret => viewLoader.item?.takeSecret?.(secret)
                        onCancelled: root.escapeView()
                        onKeyPressed: event => {
                            if (Search.opensSheet(event.key, event.modifiers) && root.claimKey(event))
                                event.accepted = true;
                        }
                    }

                    Row {
                        id: argRow

                        x: query.x + query.contentWidth + Appearance.padding.small
                        z: 1
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!root.argCommand
                        spacing: Appearance.padding.small

                        Repeater {
                            id: argRepeater

                            model: root.argList.length

                            ArgumentBox {
                                required property int index

                                argument: root.argList[index] ?? null
                                widest: Math.max(Appearance.sizes.rowHeight * 2, (field.width - argRow.x) / Math.max(1, root.argList.length) - argRow.spacing)
                                text: root.argTexts[index] ?? ""
                                completion: {
                                    const hit = root.argCompletion(index);
                                    const typed = root.argTexts[index] ?? "";
                                    return hit && hit.title.toLowerCase().indexOf(typed.toLowerCase()) === 0 ? hit.title.slice(typed.length) : "";
                                }
                                missing: root.argMissing.includes(root.argList[index]?.key ?? "")
                                onEdited: text => root.setArg(index, text)
                                onPressed: event => root.argKey(index, event)
                            }
                        }
                    }

                    StyledText {
                        anchors.left: query.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: viewIn.viewShown > 0 && !root.filtering && !root.pageSecret
                        opacity: viewIn.viewShown
                        text: root.viewWord
                        font.pixelSize: Appearance.font.size.normal
                        elide: Text.ElideRight
                    }

                    Item {
                        id: choicePill

                        Accessible.role: Accessible.Button
                        Accessible.name: choicePill.chosen?.label ?? ""
                        Accessible.onPressAction: if (choicePill.visible)
                            root.chooseFilter()

                        readonly property var choices: root.shownView ? viewLoader.item?.choices ?? [] : []
                        readonly property var chosen: choicePill.choices[viewLoader.item?.choice ?? 0] ?? null

                        visible: choicePill.choices.length > 0
                        opacity: viewIn.viewShown
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: choiceRow.implicitWidth + Appearance.padding.normal * 2
                        height: choiceRow.implicitHeight + Appearance.padding.small * 2

                        SquircleRect {
                            anchors.fill: parent
                            pill: "object"
                            color: choiceHover.hovered ? Appearance.colour.fillStrong : Appearance.colour.fill
                        }

                        Row {
                            id: choiceRow

                            anchors.centerIn: parent
                            spacing: Appearance.padding.small

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: choicePill.chosen?.icon ?? ""
                                size: Appearance.icon.small
                                color: Appearance.colour.textDim
                            }

                            StyledText {
                                Accessible.ignored: true

                                anchors.verticalCenter: parent.verticalCenter
                                text: choicePill.chosen?.label ?? ""
                                font.pixelSize: Appearance.font.size.small
                                color: Appearance.colour.textDim
                            }

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "expand_more"
                                size: Appearance.icon.small
                                color: Appearance.colour.textFaint
                            }
                        }

                        HoverHandler {
                            id: choiceHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.chooseFilter()
                        }
                    }
                }

                Separator {
                    id: separator

                    width: parent.width
                }

                AnswerRow {
                    id: answerRow

                    width: parent.width
                    iconSize: Appearance.sizes.launcherIcon
                    rowHeight: root.rowPitch
                    labelSize: Appearance.font.size.normal

                    result: root.answer?.missing ? root.answer : null
                    expression: query.text
                    holds: root.answerHolds

                    offersSymbols: true
                    symbolsOpen: root.symbolsOpen
                    onSymbols: root.symbolsOpen = !root.symbolsOpen

                    onCopied: {
                        root.answerHolds = true;
                        root.accept();
                    }
                }

                AnswerCard {
                    id: answerCard

                    width: parent.width
                    answer: root.answer?.missing ? null : root.answer
                    typed: query.text
                    holds: root.answerHolds

                    offersSymbols: true
                    symbolsOpen: root.symbolsOpen
                    onSymbols: root.symbolsOpen = !root.symbolsOpen

                    onCopied: {
                        root.answerHolds = true;
                        root.accept();
                    }
                }

                AssistantCard {
                    id: assistantCard

                    width: parent.width
                    iconSize: Appearance.sizes.launcherIcon
                    rowHeight: root.rowPitch
                    typed: query.text

                    onCopied: {
                        Assistant.copy();
                        root.hide();
                    }
                    onReplaced: {
                        root.hide();
                        Assistant.replace();
                    }
                    onChatCopied: {
                        Assistant.copyChat();
                        root.hide();
                    }
                    onContinued: {
                        Assistant.followUp();
                        query.text = "? ";
                        query.cursorPosition = query.text.length;
                        query.forceActiveFocus();
                    }
                }

                Flow {
                    id: symbols

                    width: parent.width
                    spacing: Appearance.padding.small
                    visible: root.symbolsOpen && !!root.input.text

                    Repeater {
                        model: root.symbolKeys

                        delegate: Button {
                            id: key

                            required property var modelData

                            text: key.modelData.label
                            style: "plate"

                            onClicked: root.insert(key.modelData.insert)
                            onHoveredChanged: root.tip(key, key.modelData.tip ?? key.modelData.insert, key.height, key.hovered && !!key.modelData.tip)
                        }
                    }

                }

                Item {
                    id: body

                    width: parent.width
                    height: Math.max(0, panel.fullHeight - y - Appearance.padding.large)

                    Loader {
                        id: viewLoader

                        y: (1 - viewIn.viewShown) * Appearance.padding.large
                        width: root.viewWidth - Appearance.padding.large * 2
                        height: parent.height
                        active: !!root.shownView || viewIn.value > 0
                        visible: viewIn.viewShown > 0
                        opacity: viewIn.viewShown
                        sourceComponent: root.viewComponent

                        Binding {
                            target: viewLoader.item
                            property: "typed"
                            value: root.viewWord
                            when: viewLoader.status === Loader.Ready
                        }

                        Binding {
                            target: viewLoader.item
                            property: "query"
                            value: query.text
                            when: viewLoader.status === Loader.Ready && root.filtering
                        }

                        Binding {
                            target: viewLoader.item
                            property: "view"
                            value: root.shownView
                            when: viewLoader.status === Loader.Ready && root.filtering
                        }

                        Binding {
                            target: viewLoader.item
                            property: "selection"
                            value: query.selectedText
                            when: viewLoader.status === Loader.Ready && root.filtering
                        }

                        Connections {
                            target: viewLoader.item
                            ignoreUnknownSignals: true

                            function onLeave(what: var): void {
                                root.hide();
                                what();
                            }

                            function onLaunch(what: var): void {
                                root.launch(what);
                            }

                            function onBack(): void {
                                root.closeView();
                            }

                            function onEscaped(): void {
                                root.escapeView();
                            }

                            function onRetitle(text: string): void {
                                root.viewWord = text;
                            }

                            function onCleared(): void {
                                query.text = "";
                            }

                            function onCommit(): void {
                                pageSecretField.submit();
                            }

                            function onAsks(item: Item, actions: var, x: real, y: real): void {
                                const at = item.mapToItem(sheet, x, y);
                                sheet.popup(at.x, at.y, actions);
                            }
                        }
                    }

                    Item {
                        id: quickLaunch

                        readonly property real icon: Math.round(Appearance.sizes.launcherIcon * 1.75)
                        readonly property real cell: quickLaunch.icon + Appearance.padding.large * 2
                        readonly property real gap: root.pinnedApps.length && root.recentApps.length ? Appearance.padding.normal * 2 + separator.height : 0
                        readonly property real full: (root.tiles.length ? root.tiles[root.tiles.length - 1].row + 1 : 0) * quickLaunch.cell + quickLaunch.gap

                        width: parent.width
                        height: quickLaunch.full
                        visible: gridIn.value > 0.002
                        enabled: root.quick
                        opacity: gridIn.value * gridIn.value

                        Separator {
                            visible: quickLaunch.gap > 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: root.pinnedRows * quickLaunch.cell + (quickLaunch.gap - height) / 2
                            width: root.tileColumns * quickLaunch.cell - Appearance.padding.large * 2
                        }

                        Repeater {
                            id: tileRepeater

                            model: root.tiles

                            delegate: Item {
                                id: cell

                                Accessible.role: Accessible.Button
                                Accessible.name: cell.modelData.entry.name ?? ""
                                Accessible.selected: cell.chosen
                                Accessible.onPressAction: cell.pressFromTree()

                                function pressFromTree(): void {
                                    if (!pointer.enabled || !root.quick)
                                        return;
                                    root.tile = cell.index;
                                    root.accept();
                                }

                                required property var modelData
                                required property int index

                                readonly property bool chosen: cell.index === root.tile
                                readonly property bool named: cell.chosen && root.quick && root.tileKeyed && !root.asking && root.lifted < 0
                                readonly property real drop: (cell.height + quickLaunch.icon) / 2 + Appearance.padding.card

                                readonly property bool grabbed: root.lifted === cell.index
                                readonly property real homeX: quickLaunch.width / 2 + (cell.modelData.slot - 0.5) * quickLaunch.cell
                                readonly property real homeY: cell.modelData.row * quickLaunch.cell + (cell.modelData.pinned ? 0 : quickLaunch.gap)
                                readonly property var shownSpot: cell.modelData.pinned ? Search.gridSpot(Search.draggedSlot(cell.index, root.lifted, root.liftedTo), root.pinnedApps.length, root.tileColumns) : null
                                onNamedChanged: root.tip(cell, cell.modelData.entry.name ?? "", cell.drop, cell.named)
                                onGrabbedChanged: if (!cell.grabbed) {
                                    slideX.release();
                                    slideY.release();
                                }

                                Component.onCompleted: {
                                    const landing = root.landing;
                                    if (!landing || !cell.modelData.pinned || landing.id !== cell.modelData.entry.id)
                                        return;
                                    slideX.value = landing.x - cell.homeX;
                                    slideY.value = landing.y - cell.homeY;
                                    rise.value = 1.1;
                                }

                                x: cell.homeX + slideX.value
                                y: cell.homeY + slideY.value
                                z: cell.grabbed ? 2 : 0
                                width: quickLaunch.cell
                                height: quickLaunch.cell
                                scale: rise.value

                                Spring {
                                    id: slideX

                                    target: cell.shownSpot ? (cell.shownSpot.slot - cell.modelData.slot) * quickLaunch.cell : 0
                                }

                                Spring {
                                    id: slideY

                                    target: cell.shownSpot ? (cell.shownSpot.row - cell.modelData.row) * quickLaunch.cell : 0
                                }

                                Spring {
                                    id: rise

                                    value: 1
                                    epsilon: 0.002
                                    target: cell.grabbed ? 1.1 : 1
                                }

                                SquircleRect {
                                    anchors.centerIn: parent
                                    width: quickLaunch.icon + Appearance.padding.card * 2
                                    height: width
                                    radius: Appearance.rounding.normal
                                    color: cell.chosen ? Appearance.colour.fillStrong : Appearance.colour.fill
                                    opacity: cell.chosen || pointer.containsMouse ? 1 : 0

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Appearance.animation.fade.fast
                                        }
                                    }
                                }

                                Image {
                                    id: art

                                    anchors.centerIn: parent
                                    width: quickLaunch.icon
                                    height: quickLaunch.icon
                                    sourceSize.width: width * Screen.devicePixelRatio
                                    sourceSize.height: height * Screen.devicePixelRatio
                                    source: cell.modelData.entry.icon ? Quickshell.iconPath(cell.modelData.entry.icon, true) : ""
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    smooth: true
                                    visible: status === Image.Ready
                                }

                                Icon {
                                    anchors.centerIn: parent
                                    visible: art.status !== Image.Ready
                                    size: quickLaunch.icon * 0.6
                                    name: "apps"
                                    color: cell.chosen ? Appearance.colour.text : Appearance.colour.textDim
                                }

                                MouseArea {
                                    id: pointer

                                    Accessible.ignored: true

                                    anchors.fill: parent
                                    enabled: !root.asking
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: cell.grabbed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                                    property bool held: false
                                    property bool moved: false
                                    property point from: Qt.point(0, 0)

                                    pressAndHoldInterval: Appearance.animation.longPress

                                    onContainsMouseChanged: root.tip(cell, cell.modelData.entry.name ?? "", cell.drop, pointer.containsMouse && root.lifted < 0)

                                    onPressed: mouse => {
                                        pointer.held = false;
                                        pointer.moved = false;
                                        pointer.from = Qt.point(mouse.x, mouse.y);
                                    }

                                    onPositionChanged: mouse => {
                                        if (!pointer.pressed || !(mouse.buttons & Qt.LeftButton) || !cell.modelData.pinned)
                                            return;
                                        if (!pointer.moved) {
                                            if (!cell.grabbed && Math.hypot(mouse.x - pointer.from.x, mouse.y - pointer.from.y) < Qt.styleHints.startDragDistance)
                                                return;
                                            pointer.moved = true;
                                            root.tip(cell, "", cell.drop, false);
                                            root.lift(cell.index);
                                        }
                                        const at = cell.mapToItem(quickLaunch, mouse.x, mouse.y);
                                        slideX.hold(at.x - pointer.from.x - cell.homeX);
                                        slideY.hold(at.y - pointer.from.y - cell.homeY);
                                        root.dragTile(at.x - pointer.from.x + cell.width / 2, at.y - pointer.from.y + cell.height / 2);
                                    }

                                    onPressAndHold: mouse => {
                                        if (pointer.moved)
                                            return;
                                        pointer.held = true;
                                        root.tile = cell.index;
                                        if (!cell.modelData.pinned) {
                                            root.ask(cell, cell.modelData.entry, mouse.x, mouse.y);
                                            return;
                                        }
                                        root.tip(cell, "", cell.drop, false);
                                        root.lift(cell.index);
                                    }

                                    onReleased: mouse => {
                                        if (!cell.grabbed)
                                            return;
                                        if (pointer.moved) {
                                            root.dropTile(cell.x, cell.y);
                                            return;
                                        }
                                        root.lifted = -1;
                                        root.liftedTo = -1;
                                        root.ask(cell, cell.modelData.entry, mouse.x, mouse.y);
                                    }

                                    onCanceled: {
                                        if (!cell.grabbed)
                                            return;
                                        if (pointer.moved)
                                            root.dropTile(cell.x, cell.y);
                                        else
                                            root.lifted = -1;
                                    }

                                    onClicked: mouse => {
                                        if (pointer.held || pointer.moved)
                                            return;
                                        root.tile = cell.index;
                                        if (mouse.button === Qt.RightButton)
                                            root.ask(cell, cell.modelData.entry, mouse.x, mouse.y);
                                        else
                                            root.accept();
                                    }
                                }
                            }
                        }
                    }

                    GlideList {
                        id: list

                        Accessible.role: Accessible.List
                        Accessible.name: "Results"

                        readonly property real needed: Math.max(root.rowPitch, root.results.reduce((sum, r) => sum + (r.header ? root.headerPitch : r.span === 0 ? root.fitOf(r.key) : root.rowPitch * (r.span ?? 1)), 0))

                        y: (quickLaunch.full + Appearance.padding.large) * gridIn.value
                        width: parent.width
                        height: gridIn.value > 0 ? root.height : Math.max(0, body.height - y)
                        visible: viewIn.listShown > 0
                        enabled: !root.quick && !root.shownView
                        opacity: (1 - gridIn.value) * viewIn.listShown
                        clip: true

                        readonly property real fade: Appearance.font.line.normal * 1.5

                        revealMargin: list.layer.enabled ? list.fade : 0

                        layer.enabled: list.contentHeight > list.height
                        layer.effect: ShaderEffect {
                            readonly property vector4d fades: Qt.vector4d(list.atYBeginning ? 0 : list.fade, list.atYEnd ? 0 : list.fade, height, 1)

                            fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
                        }

                        model: ScriptModel {
                            values: root.results
                            objectProp: "slot"
                        }

                        cacheBuffer: root.rowPitch * 4

                        delegate: Item {
                            id: line

                            required property var modelData
                            required property int index

                            width: list.width
                            height: line.modelData.header ? root.headerPitch : line.modelData.span === 0 ? line.fitted : root.rowPitch * (line.modelData.span ?? 1)

                            StyledText {
                                visible: !!line.modelData.header
                                anchors.left: parent.left
                                anchors.leftMargin: Appearance.padding.normal
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: Appearance.padding.small / 2
                                text: line.modelData.title ?? ""
                                font.pixelSize: Appearance.font.size.small
                                color: Appearance.colour.textFaint
                            }

                            SquircleRect {
                                visible: !!line.modelData.going
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: Appearance.stroke.ring * 2
                                height: line.height - Appearance.padding.normal * 2
                                pill: "object"
                                color: Appearance.colour.alarm
                                z: 1
                            }

                            MenuRow {
                                id: row

                                Accessible.name: line.modelData.secret && !line.modelData.armed ? "Secret" : line.modelData.label ?? ""
                                Accessible.description: line.modelData.columns ? [row.detail, ...line.modelData.columns.map(column => column.text)].filter(Boolean).join(", ") : row.detail

                                visible: !line.modelData.header
                                opacity: line.modelData.faded ? 0.45 : 1
                                width: parent.width
                                height: line.height
                                iconSize: Appearance.sizes.launcherIcon
                                rowHeight: root.rowPitch

                                labelSize: Appearance.font.size.normal
                                inlineDetail: true

                                iconSource: line.carded ? "" : line.modelData.iconSource ?? ""
                                glyph: line.carded ? "" : line.modelData.glyph ?? ""
                                icon: line.carded ? "" : line.modelData.icon ?? "apps"
                                mark: line.modelData.swatch ? swatch : null
                                label: line.carded ? "" : row.hovered && line.modelData.revealLabel ? line.modelData.revealLabel : line.modelData.label ?? ""
                                detail: line.carded ? "" : line.modelData.detail ?? ""
                                detailShared: root.detailStarts[line.index] ?? 0
                                columns: line.modelData.columns ?? []
                                trailingRoom: line.modelData.columns ? root.switchWidth + Appearance.padding.normal * 2 : 0

                                selected: line.index === root.selected && !root.answerHolds && !assistantCard.holds

                                askable: true
                                onActivated: root.chooseRow(line.index)
                                onAsked: (x, y) => {
                                    root.steered = true;
                                    root.selected = line.index;
                                    root.ask(row, line.modelData, x, y);
                                }

                                Row {
                                    id: trail

                                    spacing: Appearance.padding.small
                                    rightPadding: line.modelData.toggle !== undefined ? Appearance.padding.normal : 0

                                    Repeater {
                                        model: line.modelData.armed ? [] : (line.modelData.tags ?? []).concat([line.modelData.alias, Chords.chordText(line.modelData.hotkey ?? "")]).filter(Boolean)

                                        delegate: RowTag {
                                            required property string modelData

                                            anchors.verticalCenter: parent?.verticalCenter
                                            text: modelData
                                        }
                                    }

                                    Loader {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: active
                                        active: !!line.modelData.reserve && !line.shownButtons.length

                                        sourceComponent: Button {
                                            Accessible.ignored: true

                                            opacity: 0
                                            enabled: false
                                            icon: line.modelData.reserve.icon
                                            text: line.modelData.reserve.text
                                            style: "ring"
                                            size: 0
                                        }
                                    }

                                    Repeater {
                                        model: line.shownButtons

                                        delegate: Button {
                                            id: button

                                            Accessible.name: button.modelData.label

                                            required property var modelData
                                            required property int index

                                            icon: button.modelData.icon
                                            iconFill: button.modelData.fill ? 1 : 0
                                            text: line.modelData.armed ? "" : button.modelData.short ?? button.modelData.label
                                            style: "ring"
                                            alarm: button.modelData.alarm ?? false
                                            size: 0

                                            onClicked: (line.buttons[button.index] ?? button.modelData).run()
                                        }
                                    }

                                    StyledText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !!line.modelData.slider
                                        width: Math.max(Appearance.font.size.small * 3, implicitWidth)
                                        horizontalAlignment: Text.AlignRight
                                        text: !line.modelData.slider ? "" : line.modelData.slider.text ? line.modelData.slider.text() : `${Math.round(line.modelData.slider.value() * 100)}%`
                                        font.pixelSize: Appearance.font.size.small
                                        color: line.modelData.toggle === false ? Appearance.colour.textFaint : Appearance.colour.textDim
                                    }

                                    Loader {
                                        anchors.verticalCenter: parent.verticalCenter
                                        active: !!line.modelData.slider && !line.modelData.slider.bare && !line.rekeying
                                        visible: active

                                        sourceComponent: Slider {
                                            Accessible.name: line.modelData.label ?? ""

                                            width: root.panelWidth * 0.22
                                            to: line.modelData.slider?.to ?? 1
                                            warnAbove: line.modelData.slider?.warnAbove ?? 1
                                            value: line.modelData.slider ? line.modelData.slider.value() : 0
                                            dimmed: line.modelData.toggle === false
                                            onMoved: v => line.modelData.slider.set(v)
                                        }
                                    }

                                    Loader {
                                        anchors.verticalCenter: parent.verticalCenter
                                        active: line.modelData.toggle !== undefined && !line.rekeying
                                        visible: active

                                        sourceComponent: Toggle {
                                            Accessible.name: line.modelData.label ?? ""

                                            height: Appearance.font.size.normal
                                            width: root.switchWidth
                                            checked: !!line.modelData.toggle
                                            onToggled: search.activate(line.modelData)
                                        }
                                    }
                                }
                            }

                            readonly property bool carded: !line.modelData.header && !!line.modelData.card

                            function claimRowKey(event: var): bool {
                                return typeof card.item?.claimKey === "function" && !!card.item.claimKey(event);
                            }
                            readonly property real fitted: Math.max(root.rowPitch, Math.min(root.rowPitch * 12, card.item?.implicitHeight ?? root.rowPitch))

                            readonly property string fitNote: line.modelData.span === 0 ? `${line.modelData.key}\n${line.fitted}` : ""

                            onFitNoteChanged: if (line.fitNote)
                                root.noteFit(line.modelData.key, line.fitted)

                            Loader {
                                id: card

                                anchors.fill: row
                                anchors.leftMargin: Appearance.padding.normal
                                anchors.rightMargin: Appearance.padding.normal + (trail.width > 0 ? trail.width + Appearance.padding.normal : 0)
                                active: line.carded
                                opacity: row.opacity
                                sourceComponent: line.modelData.card ?? null
                            }

                            Binding {
                                target: card.item
                                property: "row"
                                value: line.modelData
                                when: card.item !== null
                            }

                            Binding {
                                target: card.item
                                property: "selected"
                                value: row.selected
                                when: card.item !== null
                            }

                            Component {
                                id: swatch

                                SquircleRect {
                                    width: Appearance.sizes.launcherIcon
                                    height: Appearance.sizes.launcherIcon
                                    radius: Appearance.rounding.small
                                    color: line.modelData.swatch ?? "transparent"
                                    stroke: Appearance.colour.seam
                                    strokeWidth: Appearance.sizes.seam
                                }
                            }

                            HoverHandler {
                                id: lineHover
                            }

                            readonly property string rowKey: line.modelData.key ?? ""
                            property bool rekeying: false

                            onRowKeyChanged: {
                                line.rekeying = true;
                                line.rekeying = false;
                            }

                            readonly property bool opened: !line.modelData.header && !root.asking && !root.capture && (line.index === root.selected && !root.answerHolds && !assistantCard.holds && root.settled || lineHover.hovered)

                            property var shownButtons: []
                            property string shownSignature: ""

                            function showButtons(): void {
                                const signature = line.buttons.map(b => `${b.icon}|${b.short ?? b.label}|${b.fill ? 1 : 0}|${b.alarm ? 1 : 0}`).join(",");
                                if (signature === line.shownSignature)
                                    return;
                                line.shownSignature = signature;
                                line.shownButtons = line.buttons;
                            }

                            onButtonsChanged: line.showButtons()
                            Component.onCompleted: {
                                line.showButtons();
                                if (line.fitNote)
                                    root.noteFit(line.modelData.key, line.fitted);
                            }

                            readonly property var buttons: {
                                if (!line.opened || line.carded && !line.modelData.armed)
                                    return [];
                                if (line.modelData.armed)
                                    return search.confirmActions(line.modelData);
                                const all = root.actionsFor(line.modelData);
                                const acts = all[0]?.button ? all : all.slice(1);
                                const shown = acts.filter(a => !a.tucked && !a.children);
                                return shown.length === acts.length && shown.length <= root.buttonLimit ? shown : [...shown.slice(0, root.buttonLimit - 1), {
                                        icon: "more_horiz",
                                        label: "More",
                                        run: () => root.ask(row, line.modelData, row.width - Appearance.padding.large, row.height / 2)
                                    }];
                            }
                        }

                        StyledText {
                            id: empty

                            visible: !root.results.length && !root.answer && !assistantCard.shown
                            text: query.text ? (search.contentNote ? `nothing matches, inside files ${search.contentNote}` : "nothing matches") : "no applications found"
                            color: Appearance.colour.textFaint
                            font.pixelSize: Appearance.font.size.small
                        }
                    }
                }
            }
        }

        FloatingTooltip {
            id: hint

            shown: !!root.tipHost && !root.asking
        }

        ShortcutInhibitor {
            window: root.QsWindow.window
            enabled: root.open && root.capture?.kind === "hotkey"
        }

        Peek {
            id: peek

            readonly property real gap: Appearance.padding.large
            readonly property real spaceRight: root.width - root.inset - (panel.x + panel.width + peek.gap)
            readonly property real spaceLeft: panel.x - peek.gap - root.inset
            readonly property bool roomRight: peek.spaceRight >= peek.naturalWidth || peek.spaceRight >= peek.spaceLeft
            readonly property bool fits: peek.limit >= Appearance.sizes.launcherWidth * 0.3 && peek.fullWidth <= peek.limit + 1

            parent: root
            x: peek.roomRight ? panel.x + panel.width + peek.gap : panel.x - peek.gap - peek.width
            y: panel.y + Math.max(root.inset - panel.y, Math.min(0, root.height - root.inset - panel.y - peek.height))
            z: 50

            row: root.shownView ? viewLoader.item?.peekRow ?? null : root.results[root.selected] ?? null
            colour: root.answerColour || (root.answerHolds || !peek.row?.peekColour ? "" : search.colourEdit?.key === peek.row.key ? search.colourEdit.hex : peek.row.peekColour)
            growsLeft: !peek.roomRight
            limit: peek.roomRight ? peek.spaceRight : peek.spaceLeft
            wanted: root.open && panel.arrived && !root.quick && root.settled && !root.capture && (!root.shownView || !!viewLoader.item?.peekRow) && !root.asking && (!root.answerHolds || !!root.answerColour) && !assistantCard.holds && peek.fits
            longestFrame: root.longestFrame

            onColourPicked: (hex, done) => root.takeColour(hex, done)
        }
    }

    ActionSheet {
        id: sheet

        anchors.fill: parent
        z: 100

        Keys.onPressed: event => {
            event.accepted = true;
            if (sheet.key(event) || [Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta].includes(event.key))
                return;
            sheet.close();
            if (event.text && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text.charCodeAt(0) >= 32) {
                query.forceActiveFocus();
                query.insert(query.cursorPosition, event.text);
            }
        }

        Connections {
            target: list

            function onContentYChanged(): void {
                sheet.close();
            }
        }

        onClosed: if (root.open)
            Qt.callLater(root.focusInput)
    }
}
