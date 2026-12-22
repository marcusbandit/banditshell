pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: "Launcher"
    Accessible.ignored: !root.open

    required property real originX
    required property real inset

    readonly property var concept: loader.item

    readonly property bool alphabetical: Config.values.launcher.concept === "alphabet"

    readonly property bool open: root.concept?.open ?? false
    readonly property bool aside: root.concept?.aside ?? false

    property bool staged: false
    readonly property bool taken: root.open && !root.staged

    function stage(): void {
        root.staged = true;
        const concept = root.build();
        concept.show(LivePreview.words);
        concept.restoreTo = "";
    }

    Connections {
        target: LivePreview

        function onWordsChanged(): void {
            if (root.staged && root.concept?.input)
                root.concept.input.text = LivePreview.words;
        }
    }

    function takeOver(): void {
        if (!root.staged)
            return;
        root.concept.restoreTo = Hypr.focusedOn(root.concept.screenName);
        root.staged = false;
    }

    function unstage(): void {
        if (!root.staged)
            return;
        root.concept?.hide();
        root.staged = false;
    }

    readonly property bool reading: root.open && (root.concept?.pageReads ?? false)
    readonly property var blobs: root.concept?.blobs ?? []
    readonly property bool glassBeneath: root.blobs.length > 0
    readonly property Item maskItem: root.concept?.maskItem ?? null

    readonly property real drawnHeight: root.concept?.drawnHeight ?? 0
    readonly property real reach: root.concept?.travel ?? 0
    readonly property real tabWidth: root.concept?.tabWidth ?? 0
    readonly property real placedAt: root.concept?.placedAt ?? -1
    readonly property int resultCount: root.concept?.resultCount ?? 0
    readonly property string scrollInfo: root.concept?.scrollInfo ?? "-"

    function build(span = undefined): var {
        if (!loader.active || loader.status === Loader.Loading) {
            loader.asynchronous = false;
            loader.active = true;
            if (span === undefined)
                Trace.note("built");
            else
                Trace.step("built", span);
        }
        return loader.item;
    }

    function show(text = ""): void {
        const span = root.open ? null : Trace.begin("launcher open", loader.active ? "" : "first");
        root.takeOver();
        root.build(span).show(text);
        Trace.step("shown", span);
    }

    function showPage(text: string, choice = ""): void {
        const span = root.open ? null : Trace.begin("launcher open", loader.active ? "" : "first");
        const concept = root.build(span);
        root.takeOver();
        if (concept.showPage)
            concept.showPage(text, choice);
        else
            concept.show(text);
        Trace.step("shown", span);
    }

    readonly property string page: root.concept?.shownView?.name ?? ""

    function hide(): void {
        const span = root.open ? Trace.begin("launcher close") : null;
        root.concept?.hide();
        root.staged = false;
        Trace.step("hidden", span);
    }

    function toggle(): void {
        if (root.staged)
            return root.show();
        const span = Trace.begin(`launcher ${root.open ? "close" : "open"}`, loader.active ? "" : "first");
        root.build(span).toggle();
        Trace.step(root.open ? "shown" : "hidden", span);
    }

    readonly property real panelWidth: root.concept?.panelWidth ?? (root.alphabetical ? Config.values.launcher.alphabet.width : Appearance.sizes.launcherWidth)

    function scrub(fraction: real): void {
        const concept = root.build();
        if (concept.scrubTo)
            concept.scrubTo(fraction);
    }

    function dragTo(fraction: real, aside: real, from: real): void {
        const concept = root.build();
        root.takeOver();
        if (concept.dragTo)
            concept.dragTo(fraction, aside, from);
    }

    function dragEnd(open: bool): void {
        if (!open && !root.concept)
            return;
        const concept = root.build();
        if (concept.dragEnd)
            concept.dragEnd(open);
        else if (open)
            concept.show();
    }

    readonly property bool idle: loader.active && !root.open && root.drawnHeight <= 0.5 && root.blobs.length === 0

    onIdleChanged: {
        if (root.idle)
            release.restart();
        else
            release.stop();
    }

    Timer {
        id: release

        interval: 15000
        onTriggered: {
            if (!root.idle)
                return;
            loader.active = false;
            Qt.callLater(gc);
        }
    }

    Loader {
        id: loader

        anchors.fill: parent
        enabled: !root.staged

        active: false
        sourceComponent: root.alphabetical ? alphabet : list

        onLoaded: if (loader.asynchronous) {
            loader.asynchronous = false;
            Trace.note("built");
        }
    }

    Component {
        id: list

        ListLauncher {
            originX: root.originX
            inset: root.inset
        }
    }

    Component {
        id: alphabet

        AlphabetLauncher {
            originX: root.originX
            inset: root.inset
        }
    }
}
