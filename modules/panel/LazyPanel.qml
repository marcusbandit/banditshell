import QtQuick
import qs.services

Item {
    id: root

    property string name: ""

    property Component panel: null

    property bool needed: false
    property int releaseAfter: 15000

    readonly property var item: loader.item

    readonly property bool open: root.item?.open ?? false
    readonly property var blobs: root.item?.blobs ?? []
    readonly property bool glassBeneath: root.blobs.length > 0
    readonly property Item maskItem: root.item?.maskItem ?? null

    readonly property bool built: loader.status === Loader.Ready
    readonly property bool idle: loader.active && !root.open && !root.needed && !root.glassBeneath

    onIdleChanged: {
        if (root.idle && root.releaseAfter > 0)
            release.restart();
        else
            release.stop();
    }

    Timer {
        id: release

        interval: root.releaseAfter
        onTriggered: {
            if (!root.idle)
                return;
            loader.active = false;
            Qt.callLater(gc);
        }
    }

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

    function warm(): void {
        if (loader.active)
            return;
        const span = Trace.begin(`${root.name} warm`);
        loader.asynchronous = true;
        loader.active = true;
        Trace.step("asked", span);
    }

    function show(): void {
        const span = root.open ? null : Trace.begin(`${root.name} open`, root.item ? "" : "first");
        root.build(span).show();
        Trace.step("shown", span);
    }

    function hide(): void {
        const span = root.open ? Trace.begin(`${root.name} close`) : null;
        root.item?.hide();
        Trace.step("hidden", span);
    }

    function toggle(): void {
        const span = Trace.begin(`${root.name} ${root.open ? "close" : "open"}`, root.item ? "" : "first");
        root.build(span).toggle();
        Trace.step(root.open ? "shown" : "hidden", span);
    }

    function dragTo(fraction: real, aside: real): void {
        root.build().dragTo(fraction, aside);
    }

    function dragEnd(open: bool): void {
        if (open || root.item)
            root.build().dragEnd(open);
    }

    onNeededChanged: if (root.needed)
        root.build()

    Component.onCompleted: if (root.needed)
        root.build()

    Loader {
        id: loader

        anchors.fill: parent

        active: false
        sourceComponent: root.panel

        onLoaded: if (loader.asynchronous) {
            loader.asynchronous = false;
            Trace.note("built");
        }
    }
}
