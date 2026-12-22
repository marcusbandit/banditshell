pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "urls.js" as Urls
import "keys.js" as Chords
import "deletion.js" as Deletion
import "../../services/files-commands.js" as Commands
import "../../services/files-clipboard.js" as ClipboardFiles
import "../../services/files-find.js" as Find

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: "Files"

    focus: true

    readonly property var keyNames: Chords.names(Qt)

    function chordOf(event: var): string {
        return Chords.chordOf(Qt, root.keyNames, event.key, event.modifiers, event.text);
    }

    function isChord(event: var): bool {
        return (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) !== 0;
    }

    onActiveFocusChanged: if (!root.activeFocus)
        root.copying = false

    Keys.onReleased: event => {
        if (event.key === Qt.Key_Control)
            root.copying = false;
        if (event.key === Qt.Key_Control || event.key === Qt.Key_Alt || event.key === Qt.Key_Meta)
            hints.release();
    }

    Connections {
        target: Files

        function onSearchingChanged(): void {
            if (!Files.searching)
                root.forceActiveFocus();
        }

        function onFocusChanged(): void {
            if (!Files.searching)
                root.forceActiveFocus();
        }

        function onWindowOpenChanged(): void {
            keys.clear();
            root.copying = false;
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Control)
            root.copying = true;

        if (settings.up || prompt.up || confirm.up || conflict.up)
            return;

        if (properties.up) {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                properties.close();
            event.accepted = true;
            return;
        }

        if (sheet.open) {
            sheet.key(event);
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Control) {
            hints.hold("Ctrl", event.isAutoRepeat);
            return;
        }
        if (event.key === Qt.Key_Alt) {
            hints.hold("Alt", event.isAutoRepeat);
            return;
        }
        hints.held = "";

        const typing = Files.focus === "terminal" && Files.terminalOpen;
        const chord = root.isChord(event) ? root.chordOf(event) : "";
        if (chord && Files.chords[chord] !== undefined && (!typing || Chords.windowOwns(chord, Files.chords[chord]))) {
            event.accepted = root.act(Files.chords[chord]);
            if (event.accepted)
                return;
        }

        if (typing) {
            terminal.view.key(event);
            return;
        }

        if (Files.focus === "preview" && preview.visible && root.previewKey(event))
            return;

        root.gridKey(event);
    }

    Connections {
        target: preview

        function onVisibleChanged(): void {
            if (!preview.visible && Files.focus === "preview")
                Files.focus = "grid";
        }
    }

    function previewKey(event: var): bool {
        const line = Files.zoomed(Appearance.font.line.small);
        const by = Chords.previewScroll(Qt, event.key, event.modifiers, Files.gridKeys[event.text] ?? "", Math.max(line, preview.pageHeight - line), line);
        if (by === null || !preview.scrollBy(by))
            return false;
        event.accepted = true;
        return true;
    }

    function release(): void {
        if (path.editing)
            path.stopEditing();
        if (Files.searching)
            Files.setSearching(false);
        root.forceActiveFocus();
    }

    function gridKey(event: var): void {
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;

        const chord = root.chordOf(event);
        if (chord && Files.gridKeys[chord] !== undefined) {
            event.accepted = root.act(Files.gridKeys[chord]);
            if (event.accepted)
                return;
        }

        switch (event.key) {
        case Qt.Key_Left:
            root.move(-1, shift);
            event.accepted = true;
            return;
        case Qt.Key_Right:
            root.move(1, shift);
            event.accepted = true;
            return;
        case Qt.Key_Up:
            root.stepRows(-1, shift);
            event.accepted = true;
            return;
        case Qt.Key_Down:
            root.stepRows(1, shift);
            event.accepted = true;
            return;
        case Qt.Key_PageUp:
            root.stepRows(-grid.pageRows, shift);
            event.accepted = true;
            return;
        case Qt.Key_PageDown:
            root.stepRows(grid.pageRows, shift);
            event.accepted = true;
            return;
        case Qt.Key_Home:
            root.select(0, shift);
            event.accepted = true;
            return;
        case Qt.Key_End:
            root.select(Files.visible.length - 1, shift);
            event.accepted = true;
            return;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            Files.open(Files.current);
            event.accepted = true;
            return;
        case Qt.Key_Backspace:
            Files.go(Files.parentOf(Files.cwd));
            event.accepted = true;
            return;
        case Qt.Key_Escape:
            if (FilesFind.running) {
                FilesFind.stop();
            } else if (Files.search) {
                Files.setSearch("");
            } else if (Files.picked.length > 0) {
                Files.clearPicked();
            } else {
                return;
            }
            event.accepted = true;
            return;
        }

        const action = Files.gridKeys[event.text];
        if (action)
            event.accepted = root.act(action);
    }

    function act(action: string): bool {
        if (action === "focus:preview" && !preview.visible)
            return true;

        switch (action) {
        case "left":
            root.move(-1, false);
            return true;
        case "right":
            root.move(1, false);
            return true;
        case "up":
            root.stepRows(-1, false);
            return true;
        case "down":
            root.stepRows(1, false);
            return true;
        case "first":
            root.select(0, false);
            return true;
        case "last":
            root.select(Files.visible.length - 1, false);
            return true;
        case "open":
            Files.open(Files.current);
            return true;
        case "search":
            Files.setSearching(true);
            return true;
        case "copypath":
            if (Files.pickedPaths.length > 0)
                Files.copyText(Files.pickedPaths.join("\n"));
            return true;
        case "all":
            Files.pickAll();
            return true;
        case "copy":
            Files.clip(Files.pickedPaths, false);
            return true;
        case "cut":
            Files.clip(Files.pickedPaths, true);
            return true;
        case "paste":
            Files.paste();
            return true;
        case "newfolder":
            root.newThing(false);
            return true;
        case "newfile":
            root.newThing(true);
            return true;
        case "rename":
            root.renameCurrent();
            return true;
        case "trash":
            if (Files.inTrash)
                root.confirmDelete();
            else
                Files.trash(Files.pickedPaths);
            return true;
        case "destroy":
            root.confirmDelete();
            return true;
        case "undo":
            FilesUndo.undo();
            return true;
        case "properties":
            if (Files.currentPath)
                properties.show(Files.currentPath);
            return true;
        case "path":
            path.edit();
            return true;
        case "settings":
            settings.show();
            return true;
        case "view":
            Files.toggleView();
            return true;
        case "zoomin":
            Files.zoom(0.1);
            return true;
        case "zoomout":
            Files.zoom(-0.1);
            return true;
        case "zoomreset":
            Files.zoom(0);
            return true;
        }

        return Files.act(action);
    }

    property point menuAt: Qt.point(root.width / 2, root.height / 2)

    Connections {
        target: Files

        function onCursorChanged(): void {
            root.goalColumn = -1;
        }

        function onVisibleChanged(): void {
            root.goalColumn = -1;
        }

        function onOpenersFound(path: string, kind: string, apps: var, who: string): void {
            if (who !== "files" || !Files.windowOpen)
                return;
            sheet.popup(root.menuAt.x, root.menuAt.y, Files.openerRows(path, kind, apps, what => what()), 0);
        }
    }

    function warm(): void {
        grid.warm();
    }

    function select(index: int, extend: bool): void {
        if (Files.visible.length === 0)
            return;
        const to = Math.max(0, Math.min(index, Files.visible.length - 1));
        if (extend)
            Files.extendTo(to);
        else
            Files.setCursor(to);
        grid.reveal(to, true);
        keys.keyed();
    }

    function move(delta: int, extend: bool): void {
        root.select(Math.max(0, Files.cursor) + delta, extend ?? false);
    }

    property int goalColumn: -1

    Connections {
        target: grid

        function onColumnsChanged(): void {
            root.goalColumn = -1;
        }
    }

    function stepRows(rows: int, extend: bool): void {
        const step = Chords.gridStep(Files.cursor, Files.visible.length, grid.columns, rows, root.goalColumn);
        if (step.to < 0)
            return;
        root.select(step.to, extend);
        root.goalColumn = step.goal;
    }

    function fileActions(): var {
        const picks = Files.picks;
        if (picks.length === 0)
            return [];

        const paths = Files.pickedPaths;
        const one = picks.length === 1 ? picks[0] : null;
        const acts = [];
        const restorable = picks.filter(e => e.trash?.path);

        if (restorable.length > 0)
            acts.push({
                icon: "undo",
                label: picks.length === 1 ? `Restore to ${Find.fitPlace(Files.originPlace(picks[0]), 24)}` : restorable.length === picks.length ? `Restore ${picks.length} items` : `Restore ${restorable.length} of ${picks.length}`,
                run: () => Files.restore(restorable)
            });

        if (one && one.key && !one.trash && one.kind !== "dir")
            acts.push({
                icon: "folder_open",
                label: "Show in its folder",
                run: () => Files.reveal(Files.pathOf(one))
            }, {
                icon: "open_in_new",
                label: "Open",
                run: () => Files.openWith(Files.pathOf(one))
            }, {
                icon: "apps",
                label: "Open with…",
                run: () => Files.offerOpeners(Files.pathOf(one), "files")
            });
        else if (one && one.kind === "dir")
            acts.push({
                icon: "folder_open",
                label: "Open",
                run: () => Files.open(one)
            });
        else if (one)
            acts.push({
                icon: "open_in_new",
                label: "Open",
                run: () => Files.open(one)
            }, {
                icon: "apps",
                label: "Open with…",
                run: () => Files.offerOpeners(Files.pathOf(one), "files")
            });

        acts.push({
            icon: "content_copy",
            label: "Copy",
            run: () => Files.clip(paths, false)
        });

        if (!Files.inTrash)
            acts.push({
                icon: "content_cut",
                label: "Cut",
                run: () => Files.clip(paths, true)
            });

        if (one && !one.key && !Files.inTrash)
            acts.push({
                icon: "edit",
                label: "Rename…",
                run: () => root.renameCurrent()
            });

        acts.push({
            icon: "link",
            label: paths.length === 1 ? "Copy path" : "Copy paths",
            run: () => Files.copyText(paths.join("\n"))
        });

        if (!Files.inTrash)
            acts.push({
                icon: "delete",
                label: "Move to trash",
                run: () => Files.trash(paths)
            });

        if (one)
            acts.push({
                icon: "info",
                label: "Properties",
                run: () => properties.show(Files.pathOf(one))
            });

        acts.push({
            icon: "local_fire_department",
            label: "Delete permanently…",
            alarm: true,
            run: () => root.confirmDelete()
        });

        return acts;
    }

    function folderActions(): var {
        const acts = Files.inTrash ? [] : [
            {
                icon: "create_new_folder",
                label: "New folder…",
                run: () => root.newThing(false)
            },
            {
                icon: "note_add",
                label: "New file…",
                run: () => root.newThing(true)
            }
        ];

        if (Files.clipboard.length > 0 && !Files.inTrash)
            acts.push({
                icon: "content_paste",
                label: `${Files.clipboardCut ? "Move" : "Paste"} ${Files.clipboard.length} here`,
                run: () => Files.paste()
            });

        acts.push({
            icon: Files.listed ? "grid_view" : "view_list",
            label: Files.listed ? "Icon view" : "List view",
            run: () => Files.toggleView()
        }, {
            icon: "select_all",
            label: "Select all",
            run: () => Files.pickAll()
        }, {
            icon: Files.showHidden ? "visibility_off" : "visibility",
            label: Files.showHidden ? "Hide hidden files" : "Show hidden files",
            run: () => Files.setShowHidden(!Files.showHidden)
        }, {
            icon: "terminal",
            label: Files.terminalOpen ? "Hide terminal" : "Terminal here",
            run: () => Files.act("terminal")
        }, {
            icon: "link",
            label: "Copy this path",
            run: () => Files.copyText(Files.cwd)
        }, {
            icon: "refresh",
            label: "Refresh",
            run: () => Files.refresh()
        }, {
            icon: "settings",
            label: "Settings…",
            run: () => settings.show()
        });

        if (Files.trashItems.length > 0)
            acts.push({
                icon: "local_fire_department",
                label: "Empty Trash…",
                alarm: true,
                run: () => root.confirmEmpty()
            });

        return acts;
    }

    function newThing(file: bool): void {
        if (Files.inTrash)
            return;
        prompt.ask(file ? "New file" : "New folder", file ? "untitled" : "untitled folder", 0, name => {
            if (file)
                Files.makeFile(name);
            else
                Files.makeFolder(name);
        }, name => Files.createRefusal(name), "create");
    }

    function renameCurrent(): void {
        const entry = Files.current;
        if (!entry || entry.key)
            return;
        const path = Files.pathOf(entry);

        const dot = entry.name.lastIndexOf(".");
        prompt.ask(`Rename ${entry.name}`, entry.name, dot > 0 ? dot : 0, name => Files.renameTo(path, name), name => Files.renameRefusal(path, name), "rename");
    }

    function confirmDelete(): void {
        const paths = Files.pickedPaths;
        if (paths.length === 0)
            return;

        const items = Files.picks.map(e => ({
                    name: e.name,
                    origin: Files.originPlace(e)
                }));
        confirm.ask(Deletion.what(items), Deletion.REST, "Delete", "local_fire_department", answer => Files.deleteForever(Deletion.approved(answer, paths)));
    }

    function confirmEmpty(): void {
        const all = Files.entries.filter(e => e.trash);
        if (all.length === 0)
            return;

        const shown = Files.visible.filter(e => e.trash);
        const seen = Object.create(null);
        for (const e of shown)
            seen[Files.keyOf(e)] = true;
        const listed = all.filter(e => !seen[Files.keyOf(e)]).concat(shown);
        const items = listed.map(e => e.trash);
        const rows = sizes => listed.map(e => Object.assign({
                    name: e.name,
                    hidden: !!e.hidden,
                    size: sizes && e.key in sizes ? Files.humanSize(sizes[e.key]) : ""
                }, Files.trashFrom(e)));

        confirm.ask("Empty Trash", Deletion.emptying(items.length, ""), "Empty", "local_fire_department", answer => Files.emptyTrash(Deletion.emptied(answer, items)), rows(null));
        const asked = confirm.accepted;
        Files.measureTrash(items, sizes => {
            if (!confirm.up || confirm.accepted !== asked)
                return;
            let total = 0;
            for (const key in sizes)
                total += sizes[key];
            confirm.rows = rows(sizes);
            confirm.sentence = Deletion.emptying(items.length, Files.humanSize(total));
        });
    }

    Connections {
        target: Files

        function onVisibleChanged(): void {
            if (Files.arrival && !Files.listing && Files.indexOf(Files.arrival) >= 0) {
                Files.arrival = "";
                Qt.callLater(() => grid.reveal(Files.cursor, false));
                return;
            }

            const at = FilesUndo.shown.map(name => Files.indexOf(name)).filter(index => index >= 0);
            if (at.length === 0)
                return;
            FilesUndo.shown = [];
            const first = Math.min(...at);
            Files.cursorName = Files.visible[first].name;
            Files.anchorName = Files.cursorName;
            grid.reveal(Math.max(...at), false);
            grid.reveal(first, false);
        }
    }

    readonly property real sidebarMost: Math.min(root.width * 0.4, Math.max(sidebar.natural, root.width - sidebarEdge.implicitWidth - middle.listNeed - (Files.previewOpen && !!Files.current ? Files.previewWidth : 0)))

    ActionSheet {
        id: sheet

        anchors.fill: parent
        zoom: Files.magnification
        z: 200

        Connections {
            target: Files

            function onCwdChanged(): void {
                sheet.close();
            }
        }

        onClosed: if (!Files.searching)
            Qt.callLater(root.forceActiveFocus)
    }

    NamePrompt {
        id: prompt

        anchors.fill: parent

        z: 200

        onDismissed: Qt.callLater(root.forceActiveFocus)
    }

    ConfirmPrompt {
        id: confirm

        anchors.fill: parent

        z: 200

        onDismissed: Qt.callLater(root.forceActiveFocus)
    }

    PasteConflict {
        id: conflict

        anchors.fill: parent

        z: 200

        onDismissed: Qt.callLater(root.forceActiveFocus)
    }

    Properties {
        id: properties

        anchors.fill: parent
        z: 200
    }

    FilesSettings {
        id: settings

        anchors.fill: parent
        z: 200

        onDismissed: Qt.callLater(root.forceActiveFocus)
    }

    PathBar {
        id: path

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Appearance.padding.normal

        receiving: root.dragging ? path.crumbAt(root.dragAt) : -1

        onDismissed: Qt.callLater(root.forceActiveFocus)
        onEmptyAsked: root.confirmEmpty()
    }

    Separator {
        id: rule

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: path.bottom
    }

    FilesSidebar {
        id: sidebar

        anchors.left: parent.left
        anchors.top: rule.bottom
        anchors.bottom: status.top

        width: Files.sidebarOpen ? Math.min(Math.max(Files.zoomed(Files.sidebarWidth), sidebar.natural), root.sidebarMost) : 0
        visible: width > 0
        clip: true

        receiving: root.dragging ? sidebar.pathAt(sidebar.mapFromItem(root, root.dragAt.x, root.dragAt.y)) : ""

        onTouched: root.release()
    }

    SplitHandle {
        id: sidebarEdge

        anchors.left: sidebar.right
        anchors.top: rule.bottom
        anchors.bottom: status.top

        visible: Files.sidebarOpen

        onMoved: delta => Files.sidebarWidth = Math.round(Math.max(120, Math.min(root.sidebarMost, sidebarEdge.from + delta)) / Files.magnification)
        onCommitted: Files.commitWidths()

        property int from: 0

        Connections {
            target: sidebarEdge

            function onActiveChanged(): void {
                if (sidebarEdge.active)
                    sidebarEdge.from = sidebar.width;
            }
        }
    }

    Item {
        id: middle

        anchors.left: Files.sidebarOpen ? sidebarEdge.right : parent.left
        anchors.right: parent.right
        anchors.top: rule.bottom
        anchors.bottom: status.top

        readonly property real listNeed: Appearance.padding.small * 5 + Appearance.padding.hair * 2 + Files.zoomed(Appearance.font.iconSize) + listDigit.advanceWidth * Files.nameLeast + Appearance.padding.normal * 3 + previewEdge.implicitWidth
        readonly property real previewRoom: Math.min(Files.previewWidth, width * 0.45, Files.listed ? Math.max(200, width - listNeed) : Infinity)

        TextMetrics {
            id: listDigit

            font.family: Appearance.font.family
            font.pixelSize: Files.zoomed(Appearance.font.size.small)
            text: "0"
        }
        readonly property bool roomForBoth: previewRoom >= 200

        SortHeader {
            id: sortHeader

            anchors.left: grid.left
            anchors.right: grid.right
            anchors.top: parent.top
            anchors.topMargin: Appearance.padding.small

            visible: Files.visible.length > 0
            height: visible ? implicitHeight : 0
        }

        FileGrid {
            id: grid

            anchors.left: parent.left
            anchors.top: sortHeader.bottom
            anchors.bottom: parent.bottom
            anchors.right: preview.visible ? previewEdge.left : parent.right
            anchors.leftMargin: Appearance.padding.small
            anchors.rightMargin: Appearance.padding.small
            anchors.bottomMargin: Appearance.padding.small

            entries: Files.visible
            dragging: root.dragging
            keyed: keys.active && Files.focus === "grid"
            marked: Files.search.trim() !== ""
            previewing: preview.visible
            dragPoint: root.dragging ? grid.mapFromItem(root, root.dragAt.x, root.dragAt.y) : Qt.point(-1, -1)

            onPicked: (index, modifiers) => {
                Files.focus = "grid";

                if (modifiers & Qt.ControlModifier)
                    Files.togglePick(index);
                else if (modifiers & Qt.ShiftModifier)
                    Files.extendTo(index);
                else
                    Files.setCursor(index);
            }
            onTouched: root.release()
            onActivated: index => Files.open(Files.visible[index])
            onMenuFor: (index, position) => {
                Files.focus = "grid";

                if (!Files.isPicked(Files.keyOf(Files.visible[index])))
                    Files.setCursor(index);
                const at = grid.mapToItem(root, position.x, position.y);
                root.menuAt = at;
                sheet.popup(at.x, at.y, root.fileActions(), -1);
            }
            onMenuForEmpty: position => {
                Files.focus = "grid";
                Files.clearPicked();
                const at = grid.mapToItem(root, position.x, position.y);
                root.menuAt = at;
                sheet.popup(at.x, at.y, root.folderActions(), -1);
            }
            onLifted: index => {
                if (!Files.isPicked(Files.keyOf(Files.visible[index])))
                    Files.setCursor(index);
                root.dragging = true;
                root.exported = false;

                root.placed = false;
            }
            onDragged: position => {
                const at = root.mapFromItem(grid, position.x, position.y);

                const slack = Appearance.sizes.filesTile * 4;
                if (at.x < -slack || at.y < -slack || at.x > root.width + slack || at.y > root.height + slack)
                    return;

                root.dragAt = at;

                if (!root.placed) {
                    root.placed = true;
                    return;
                }

                root.outside = at.x < 0 || at.y < 0 || at.x > root.width || at.y > root.height;
            }
            onDropped: position => root.drop(root.mapFromItem(grid, position.x, position.y))
        }

        SplitHandle {
            id: previewEdge

            anchors.right: preview.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            visible: preview.visible

            onMoved: delta => Files.previewWidth = Math.max(200, Math.min(middle.width * 0.7, previewEdge.from - delta))
            onCommitted: Files.commitWidths()

            property int from: 0

            Connections {
                target: previewEdge

                function onActiveChanged(): void {
                    if (previewEdge.active)
                        previewEdge.from = preview.width;
                }
            }
        }

        PreviewPane {
            id: preview

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Appearance.padding.normal

            width: middle.previewRoom
            visible: Files.previewOpen && middle.roomForBoth && !!Files.current

            entry: Files.current
            path: Files.currentPath

            onTouched: root.release()
        }
    }

    StyledText {
        id: status

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: failure.top

        leftPadding: Appearance.padding.normal
        rightPadding: Appearance.padding.normal
        topPadding: Appearance.padding.small
        bottomPadding: Appearance.padding.small

        text: Files.listing || Files.error ? "" : Commands.statusLine(Files.visible.length, Files.picked.length > 1 ? Files.picks : [], Files.humanSize)
        font.pixelSize: Files.zoomed(Appearance.font.size.small)
        color: Appearance.colour.textFaint
        elide: Text.ElideRight
    }

    Item {
        id: failure

        Accessible.role: Accessible.AlertMessage
        Accessible.name: failureText.text
        Accessible.onPressAction: if (failure.enabled && failure.visible)
            failure.dismiss()

        function dismiss(): void {
            Files.failure = "";
            FilesUndo.notice = "";
        }

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: terminal.top

        visible: FilesPaste.shown || Files.failure !== "" || FilesUndo.notice !== ""
        height: failure.visible ? Math.max(failureText.implicitHeight, FilesPaste.shown ? stop.implicitHeight : 0) : 0

        StyledText {
            id: failureText

            Accessible.ignored: true

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top

            leftPadding: Appearance.padding.normal
            rightPadding: Appearance.padding.normal + (FilesPaste.shown ? stop.width : 0)
            topPadding: Appearance.padding.small
            bottomPadding: Appearance.padding.small

            text: FilesPaste.shown ? FilesPaste.line : Files.failure || FilesUndo.notice
            font.pixelSize: Files.zoomed(Appearance.font.size.small)
            color: FilesPaste.shown ? Appearance.colour.text : Files.failure ? Appearance.colour.alarm : Appearance.colour.text
            elide: Text.ElideRight
        }

        Button {
            id: stop

            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            visible: FilesPaste.shown

            style: "ring"
            text: "Stop"
            interactive: !FilesPaste.stopping
            zoom: Files.magnification

            onClicked: FilesPaste.stop()
        }

        TapHandler {
            onTapped: failure.dismiss()
        }
    }

    TerminalPane {
        id: terminal

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
    }

    property bool dragging: false
    property bool incoming: false
    property bool copying: false
    property point dragAt: Qt.point(0, 0)

    property bool exported: false

    property bool placed: false

    property bool outside: false

    Timer {
        id: leaving

        interval: Appearance.animation.settle
        running: root.dragging && root.outside

        onTriggered: root.exportDrag()
    }

    function exportDrag(): void {
        const paths = Files.pickedPaths;
        if (root.exported || paths.length === 0)
            return;
        root.exported = true;
        root.dragging = false;

        exporter.Drag.mimeData = {
            "text/uri-list": Urls.uriList(paths),
            "text/plain": paths.join("\n")
        };
        exporter.Drag.active = true;
    }

    Item {
        id: exporter

        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.proposedAction: Qt.CopyAction

        Drag.onDragFinished: {
            exporter.Drag.active = false;
            root.exported = false;
        }
    }

    function destinationAt(position: point, fallback: string): string {
        const crumb = path.pathAt(path.mapFromItem(root, position.x, position.y));
        if (crumb)
            return crumb;

        if (Files.sidebarOpen) {
            const place = sidebar.pathAt(sidebar.mapFromItem(root, position.x, position.y));
            if (place)
                return place;
        }

        const index = grid.dropIndexAt(grid.mapFromItem(root, position.x, position.y));
        const target = index < 0 ? null : Files.visible[index];
        if (target && target.kind === "dir" && target.open && !Files.isPicked(Files.keyOf(target)))
            return Files.pathOf(target);

        return fallback;
    }

    function drop(position: point): void {
        root.dragging = false;

        const moving = Files.pickedPaths;
        if (moving.length === 0)
            return;

        const dir = root.destinationAt(position, "");
        if (dir)
            Files.dropInto(moving, dir, root.copying);
    }

    function receive(urls: var, position: point): void {
        root.incoming = false;
        root.dragging = false;
        const paths = urls.map(url => ClipboardFiles.path(url.toString())).filter(one => one !== "");
        const dir = root.destinationAt(position, Files.cwd);
        if (paths.length > 0 && dir)
            Files.receiveInto(paths, dir);
    }

    DropArea {
        anchors.fill: parent

        onEntered: event => {
            if (!event.hasUrls || root.exported) {
                event.accepted = false;
                return;
            }
            event.accept(Qt.CopyAction);
            root.incoming = true;
            root.dragging = true;
            root.dragAt = Qt.point(event.x, event.y);
        }
        onPositionChanged: event => {
            if (root.incoming)
                root.dragAt = Qt.point(event.x, event.y);
        }
        onExited: {
            if (root.incoming) {
                root.incoming = false;
                root.dragging = false;
            }
        }
        onDropped: event => {
            if (!root.incoming)
                return;
            event.accept(Qt.CopyAction);
            root.receive(event.urls, Qt.point(event.x, event.y));
        }
    }

    Item {
        visible: root.dragging && root.placed && !root.incoming

        x: root.dragAt.x - width / 2
        y: root.dragAt.y - height / 2
        width: Appearance.sizes.filesTile * 0.6
        height: width
        opacity: 0.85
        z: 100

        SquircleRect {
            anchors.fill: parent

            radius: Appearance.rounding.normal
            color: Appearance.colour.fillStrong
        }

        FileMark {
            anchors.centerIn: parent

            fileClass: Files.current ? Files.current.class : "unknown"
            size: parent.width * 0.5
        }

        SquircleRect {
            visible: root.copying

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: -Appearance.padding.hair
            width: parent.width * 0.4
            height: width

            pill: "object"
            color: Appearance.colour.accent

            Icon {
                anchors.centerIn: parent
                name: "add"
                size: parent.width * 0.8
                color: Appearance.colour.accentText
            }
        }
    }

    ChordHints {
        id: hints

        anchors.fill: parent
    }

    PointHandler {
        onActiveChanged: if (active)
            hints.cancel()
    }

    FocusVisible {
        id: keys
    }
}
